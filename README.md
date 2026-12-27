# Munbyn ITPP941 on Ubuntu

Experimental CUPS filter for the Munbyn ITPP941 (203 dpi).

[![Driver tests](https://github.com/beau6183/munbyn-ITPP941-ubuntu/actions/workflows/driver.yml/badge.svg?branch=main)](https://github.com/beau6183/munbyn-ITPP941-ubuntu/actions/workflows/driver.yml)

This independent project is unaffiliated with Munbyn. Munbyn does not
endorse or support it. All trademarks belong to their respective owners.

## Set up a USB printer on Ubuntu Desktop

1. Plug in the 203 dpi ITPP941, load gap labels and turn it on.
2. Open [Releases](https://github.com/beau6183/munbyn-ITPP941-ubuntu/releases)
   and download the **.deb** from alpha 2 or newer. Open it with Ubuntu
   App Center and click **Install**. The same file supports AMD64 and ARM64.
3. Open **Munbyn Printer Setup** from Applications. Choose the USB device
   and your label size. Leave sharing off for a local printer.
4. Click **Set up Munbyn_Labels** and approve the Ubuntu password prompt.
   You can then print one optional alignment label.
5. Select **Munbyn_Labels** in your application's print dialog. Check the
   paper size before printing. Existing queues and system defaults stay intact.

If no printer appears, reconnect USB and click **Find printers**. Use a
desktop account authorized to manage printers. Sharing also requires the
Ubuntu print server to allow network access. To adjust an existing queue,
use Ubuntu Settings → Printers. Remove the queue there before uninstalling
the package. Keep the package installed while any queue uses this filter.

## Architecture support

The Python filter uses distribution packages and requires no proprietary
driver. Only the optional vendor comparison requires a compatible Munbyn binary.

| Architecture | Physical printer testing |
| --- | --- |
| AMD64 (x86_64) | Ubuntu 26.04 printed raw labels. The installed alpha filter also completed a normal PDF job over USB. |
| ARM64 (aarch64) | Expected to work. Physical printing remains unverified. |

GitHub Actions runs offline tests on native Ubuntu 24.04 runners for both
architectures. The tests exercise raster conversion, PPD validation, PDF
rendering for both label sizes, preview generation and staged installation.
They also simulate macOS setup commands. See [USB validation](docs/usb-validation.md) for the hardware test.
Network printing through the independent filter remains unverified.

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

* Uncompressed CUPS v3 grayscale W only. 100 mm square and 4 by 6 (default)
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

`DESTDIR="$(mktemp -d)" ./install.sh` stages the driver and desktop app privately.
Running `sudo ./install.sh` installs them under /usr and replaces any prior
independent filter at those paths. It does not create or change queues.
Validate with `cupstestppd /usr/share/ppd/itpp941/itpp941.ppd`.
After checking stock and pending jobs, use a separate unshared test queue
with the existing USB URI and this PPD. Keep the original queue intact.
For rollback remove only the new test queue and the installed files
listed in install.sh if they were newly created.

## Connect a Mac to a shared Ubuntu queue

Use this procedure after the Ubuntu queue prints correctly and is shared
on your trusted network. The project's PPD belongs on Ubuntu because it
calls the Linux filter `itpp941.py`. A Mac can query the shared queue over
IPP for supported paper sizes and formats. The server selects the filter.

If macOS offers AirPrint, try it first. If Auto Select chooses Generic
PostScript, you can try [CUPS driverless setup](https://www.cups.org/doc/sharing.html)
instead. This procedure has not yet been verified end to end on macOS.

Run the following from the project directory on the Mac as your regular
user. The first command checks discovery and connectivity without adding
a printer. The second lets you review and confirm the installation.

```sh
./setup-macos.sh --dry-run
./setup-macos.sh
```

Choose the number for your trusted server. Bonjour may list both IPPS
(encrypted) and IPP for one printer. Prefer IPPS when available. The script
checks printer attributes and looks for a local connection to the same
host, port and queue over either protocol. Existing connections keep their
current driver and protocol. Only adding a new queue requires sudo. The
script never sends a test page.

If discovery fails, use the server's DNS name or IPv4 address and the
exact queue name from `lpstat -p` on Ubuntu. Replace the example values.

```sh
./setup-macos.sh --uri ipp://printserver.local:631/printers/Munbyn_ITPP941 --name Munbyn_IPP
```

If the local name is taken, choose another with `--name`. Check the
paper size in the print dialog before printing. For shipping labels,
select 4×6 inches. To remove a queue you created, substitute its local
name in `sudo lpadmin -h localhost -x Munbyn_IPP`.

## Build a Debian package

On Ubuntu with the offline test dependencies and dpkg installed, run
`./scripts/build-deb.sh` from the checkout. Install the resulting package
with `sudo apt install ./dist/munbyn-itpp941_0.1.0.alpha.2_all.deb`.
The package leaves existing queues unchanged.

## Maintainer releases

Every build uploads a Debian package and SHA-256 checksum to Actions.
To publish, run **Driver tests → Run workflow** on main with a new tag
such as `v0.1.0-alpha.1`, or push a version tag on the intended commit.
Leaving the manual input empty runs tests only. Alpha, beta and rc tags
produce prereleases. The workflow waits for both native package tests,
attests the tested deb and publishes it with generated notes, an SPDX
inventory and checksums. Verify a download with `sha256sum -c SHA256SUMS`
and `gh attestation verify *.deb --repo beau6183/munbyn-ITPP941-ubuntu`.

## Signed updates

[APT publishing and subscription guide](docs/apt.md). This optional feed
requires a maintainer to configure signing and deploy GitHub Pages first.
Use the release downloads until the repository URL and fingerprint are
announced. CI tests signing and package retrieval with an ephemeral key.
