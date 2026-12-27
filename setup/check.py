"""Run installed GTK wizard under Xvfb, with printing and setup mocked."""
import runpy
from unittest.mock import Mock, patch

wizard = runpy.run_path("/usr/bin/munbyn-setup", run_name="usb_setup")
env = wizard["discover"].__globals__
usb = "usb://Munbyn/ITPP941?serial=0001"
cups = Mock()
cups.getDevices.return_value = {usb: {}, "usb://Other/Printer": {}}
cups.getPrinters.return_value = {}
env["connection"] = lambda: cups
assert wizard["discover"]() == [usb]
with patch("subprocess.run") as run:
    wizard["setup"](usb, "w288h432", False)
    args = run.call_args.args[0]
    assert args[0] == "/usr/bin/pkexec" and "printer-is-shared=false" in args
    cups.getPrinters.return_value = {"Munbyn_Labels": {"device-uri": "other"}}
    try:
        wizard["setup"](usb, "w288h432", False)
    except ValueError:
        pass
    else:
        raise AssertionError("Existing queue would be overwritten")
    assert run.call_count == 1

Gtk = wizard["Gtk"]
app = Gtk.Application(application_id="io.github.beau6183.MunbynTest")
app.register()
with patch.object(wizard["Wizard"], "run_task", lambda self, fn, done: done(fn())):
    win = wizard["Wizard"](app)
    win.present()
    win.found([])
    assert not win.add.get_sensitive()
    win.search()
    assert win.add.get_sensitive()
    cups.getPrinters.return_value = {"Munbyn_Labels": {
        "device-uri": usb, "printer-make-and-model": "Munbyn ITPP941 203 dpi independent"}}
    win.configure()
    assert win.test.get_visible()
    cups.printFile.assert_not_called()
    win.test.emit("clicked")
    cups.printFile.assert_called_once()
    win.destroy()
