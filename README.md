# Munbyn ITPP941 on Ubuntu

Experimental CUPS filter for the 203 dpi model. Tested offline on Ubuntu 26.04
x86_64. No physical print or live scheduler test yet.

This independent project is unaffiliated with Munbyn. Munbyn does not
endorse or support it. All trademarks belong to their respective owners.

## License and contributions

The [MIT License](LICENSE) covers this project's original code, printer
description, documentation and test artwork. Third-party materials retain
their own licenses.

The filter was developed by inspecting the vendor driver's behavior and
comparing its output with our own. The optional comparison uses a locally
installed vendor driver. Keep vendor installers, binaries and original PPDs
outside the repository. Never commit actual shipping labels or job captures.

Use [sample.ps](sample.ps) for public examples. The included previews show
the [square label](previews/labels/w283h283-1.png) and
[4 × 6 label](previews/labels/w288h432-1.png). Verify that both come from
the synthetic sample before committing changes. Ubuntu test page renders
are excluded pending a redistribution review.

## Reproduce offline

Install Ubuntu packages cups, cups-filters, ghostscript and python3-pil.
Run `./offline.sh` for synthetic labels or `./offline.sh /path/to/label.pdf`
to test both sizes. The script writes a private temporary directory containing
raster, printer stream, PNG and logs. Treat those files as sensitive for real
shipping labels. No queue submission or device access is required.

To compare with the installed Munbyn filter on the CUPS host, save the queue PPD
and run the optional comparison from the repository directory.

```sh
p=$(mktemp)
curl -fsS localhost:631/printers/Munbyn_ITPP941.ppd > "$p" &&
  VENDOR_PPD="$p" ./offline.sh
```

The script checks the PPD without requiring a system installation, runs
cupsfilter to generate raster, then invokes the independent filter directly.
The vendor comparison uses the same raster and skips the vendor REM line.
The PPD keeps the vendor size identifiers for comparisons, producing two
Adobe size naming warnings. Square test artwork is vertically compressed
to fit. Previews show bitmap contents including white byte padding, before
the printer applies feed direction.

## Scope and findings

* Uncompressed CUPS v3 grayscale W only. 100 mm square (default) and 4 by 6
  inches. Gap 3 mm, density 6, speed 4. No automatic stock detection.
* The vendor filter crashed at getDeviceUriWithPrinterName when the default
  destination lookup returned null. PRINTER=Munbyn_ITPP941 alone worked in
  offline tests. A live CUPS job can already supply PRINTER, so this does
  not establish the cause of the historical “No pages were found” errors.
* A 0–255 ramp showed 201 as the first white value. Bits are packed MSB
  first with white right padding. The vendor emits 102 by 153 mm for 4 by 6.
* Test single copies first. Feed, rotation, scanning quality, copy handling
  through CUPS and client PDF conversion still need hardware validation.

## Installation for later testing

`DESTDIR="$(mktemp -d)" ./install.sh` stages the two files privately.
Running `sudo ./install.sh` installs them under /usr and replaces any prior
independent filter at those paths. It does not create or change queues.
Validate with `cupstestppd /usr/share/ppd/itpp941/itpp941.ppd`.
After checking stock and pending jobs, use a separate unshared test queue
with the existing USB URI and this PPD. Keep the original queue intact.
For rollback remove only the new test queue and the two installed files
listed in install.sh if they were newly created.
