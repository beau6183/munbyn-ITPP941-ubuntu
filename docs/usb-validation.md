# USB validation for maintainers

Use a 203 dpi ITPP941 with 4×6 gap labels loaded. Check for a clear
paper path and wait until existing jobs finish. Keep any working queue
intact. Only use one queue at a time for the same USB device.

1. Install the release package and run `cupstestppd /usr/share/ppd/itpp941/itpp941.ppd`.
2. Find the exact USB URI with `lpinfo -v`. Confirm the test name is unused
   with `lpstat -v`. Set `uri` to the full URI, including its serial number.
3. Create an unshared queue and confirm it uses the independent filter.

```sh
sudo lpadmin -p ITPP941_Test -E -v "$uri" \
  -P /usr/share/ppd/itpp941/itpp941.ppd -o printer-is-shared=false
curl -fsS http://localhost:631/printers/ITPP941_Test.ppd | grep cupsFilter
lpoptions -p ITPP941_Test -l
```

4. From the checkout, render a PDF and submit a **single** normal job.
   Avoid raw mode because it skips the filter under test.

```sh
ps2pdf sample.ps alignment.pdf
lp -d ITPP941_Test -n 1 -o job-sheets=none,none alignment.pdf
lpstat -W all -l -o ITPP941_Test
```

5. Match the job ID to the scheduler status. Inspect the print for a
   complete border, legible text, line separation and correct gap feed.
   A successful USB transfer alone cannot verify these.
6. After the test queue is empty, remove only that temporary queue with
   `sudo lpadmin -x ITPP941_Test`. Keep installed files while any other
   queue uses this driver.

## Initial validation

On Ubuntu 26.04 AMD64, the published 0.1.0 alpha 1 package passed PPD
validation. CUPS selected itpp941.py for a one-page 4×6 alignment PDF.
The USB backend sent 124,444 bytes and completed successfully. The printed
label showed all four border corners, legible text, six progressively wider
bars and distinct lines in all four groups, including the one-dot pattern.
This visual check does not establish barcode scan quality.

GitHub changed the tilde to a period in the first alpha's download name.
For that release only, run `sed 's/~/./g' SHA256SUMS | sha256sum -c -`
in the download directory. Subsequent builds normalize the asset name
before checksumming while retaining Debian version ordering internally.
