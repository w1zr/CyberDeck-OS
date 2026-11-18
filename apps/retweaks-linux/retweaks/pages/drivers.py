import re

from .. import ui
from ..util import have, log_activity, root, run

VENDORS = {"NVIDIA": "https://www.nvidia.com/en-us/drivers/unix/", "AMD": "https://www.amd.com/en/support/linux-drivers",
           "Intel": "https://www.intel.com/content/www/us/en/support/articles/000005520/graphics.html"}


def devices():
    """lspci -k: every PCI device with the kernel driver in use."""
    res, cur = [], None
    rc, txt, _ = run(["lspci", "-k"], timeout=15)
    for line in txt.splitlines():
        if line and not line[0].isspace():
            m = re.match(r"\S+ ([^:]+): (.+)", line)
            if m:
                cur = {"kind": m.group(1), "name": m.group(2), "driver": None, "modules": None}
                res.append(cur)
        elif cur and "Kernel driver in use:" in line:
            cur["driver"] = line.split(":", 1)[1].strip()
        elif cur and "Kernel modules:" in line:
            cur["modules"] = line.split(":", 1)[1].strip()
    return res


class Drivers(ui.Page):
    title = "Drivers"
    subtitle = ("On Linux most drivers come with the kernel. This page shows which driver each device uses and "
                "offers the proprietary drivers Ubuntu recommends for your hardware (ubuntu-drivers).")
    keywords = "driver nvidia amd intel gpu wifi firmware kernel ubuntu-drivers"

    def build(self):
        self.body.pack_start(ui.hbox(ui.button("Scan devices", self.scan),
                                     ui.button("Find recommended drivers", self.recommend, "rt-primary")),
                             False, False, 0)
        sw, _, self.store = ui.make_list(["Device", "Type", "Driver in use"])
        sw.set_min_content_height(300)
        self.card("Devices").add(sw)
        r = self.card("Recommended drivers")
        self.rec = ui.label("Press 'Find recommended drivers'.", "rt-sub", selectable=True)
        r.add(self.rec)
        self.install_btn = ui.button("Install recommended drivers", self.install)
        self.install_btn.set_sensitive(False)
        r.add(self.install_btn)
        v = self.card("Vendor driver pages")
        v.add(ui.hbox(*[ui.button(n, lambda u=u: ui.open_uri(u)) for n, u in VENDORS.items()]))
        self.scan()

    def scan(self):
        def done(devs):
            if isinstance(devs, tuple):
                self.say(devs[1], False)
                return
            self.store.clear()
            missing = 0
            for d in devs:
                self.store.append([d["name"], d["kind"], d["driver"] or "None"])
                missing += d["driver"] is None
            self.say(f"{len(devs)} devices; {missing} without a driver in use (often normal for bridges/unused parts).")
        ui.bg(devices, done)

    def recommend(self):
        def work():
            if not have("ubuntu-drivers"):
                ok, msg = root("apt-install", "ubuntu-drivers-common")
                if not ok:
                    return ("error", "ubuntu-drivers isn't installed and couldn't be installed: " + msg)
            rc, out, err = run(["ubuntu-drivers", "list"], timeout=120)
            return out.strip() if rc == 0 else ("error", err.strip() or "ubuntu-drivers failed.")

        def done(r):
            if isinstance(r, tuple):
                self.rec.set_text(r[1])
                return
            self.rec.set_text(("Ubuntu offers these drivers for this PC:\n" + r) if r else
                              "No extra drivers are needed: everything uses the drivers built into the kernel.")
            self.install_btn.set_sensitive(bool(r))
        self.rec.set_text("Checking...")
        ui.bg(work, done)

    def install(self):
        if ui.confirm(self.app, "Install recommended drivers?", "Runs 'ubuntu-drivers install' (packages from the "
                      "Ubuntu archive). Restart afterwards."):
            log_activity("Installing recommended drivers")
            self.run_root(root, "drivers-install", busy="Installing drivers...")
