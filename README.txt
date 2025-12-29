SMMforensic

OVERVIEW

SMMforensic is a Linux-based forensic detection tool designed to identify
potential data-only System Management Mode (SMM) attacks using OS-visible
signals, invariant validation, and behavioral drift analysis.

Unlike traditional firmware security tools that focus on code injection,
malware signatures, or firmware reflashing, SMMforensic is explicitly scoped
to detect:

  • Data-only SMM corruption.
  • Persistent SMM state manipulation.
  • Behavioral changes caused by SMM abuse.
  • Invariant violations observable from the OS.

The tool operates without attempting to read SMRAM, inject code, or use
vendor-private interfaces.

THREAT MODEL

SMMforensic targets advanced attack scenarios where:

  • The attacker does NOT inject code into SMM.
  • The attacker mutates SMM-resident data structures.
  • The attack survives OS reboots.
  • The OS and kernel remain otherwise uncompromised.
  • Traditional malware and signature-based defenses fail.

Examples of attacker capabilities include:

  • Power and thermal policy manipulation.
  • Disabling or weakening security checks.
  • Persistent state storage via EFI variables.
  • Cache-based side-channel data exfiltration.
  • Silent behavioral modification without crashes.

DETECTION STRATEGY

Because SMM memory is architecturally isolated, SMMforensic does NOT attempt
direct inspection.

Instead, it detects SMM abuse through:

  1. Invariant Violations
     - SMRAM control register drift.
     - BIOS/SMM write-protection register changes.
     - ACPI table modifications.
     - EFI variable state changes.

  2. Behavioral Drift
     - SMI / TCO interrupt rate anomalies.
     - Power management and CPU frequency policy changes.
     - Firmware/SMM-related kernel log signature changes.

  3. Persistence Indicators
     - State changes surviving reboots.
     - Configuration drift without authorized firmware updates.

This approach mirrors how measured boot and attestation systems reason about
firmware integrity, but in a human-readable and OS-accessible form.

SCRIPT MODES

When executed, smmforensic.sh presents an interactive menu with two options.

Option 1: Create Immutable SMM Baseline

Creates a baseline snapshot of SMM-relevant invariants and behavioral signals.

The baseline is stored as a plain-text file in the current working directory
and includes:

  • SMRAM control register value.
  • BIOS control register value.
  • ACPI table hash.
  • EFI variable snapshot hash.
  • Powercap configuration hash.
  • CPU frequency policy hash.
  • Firmware/SMM-related kernel log signature hash.
  • Baseline SMI interrupt rate.

This baseline should be generated on a known-good system state.

Option 2: Compare Two SMM Baselines

Prompts the user for the exact paths of two baseline files and performs a
field-by-field comparison.

Results are displayed:

  • In a formatted terminal table.
  • With clear signal names and interpretations.
  • With anomalies and threats highlighted in RED.
  • Logged to a comparison report in the current directory.

Any detected drift or missing data is treated as a potential indicator of
SMM data-only abuse.

OUTPUT INTERPRETATION

Status Values:

  OK
    - No drift detected for the signal.

  ALERT
    - Invariant violation or behavioral drift detected.
    - Possible SMM data-only attack or persistent manipulation.

An ALERT does NOT prove compromise.
It indicates that expected SMM-adjacent invariants no longer hold.

LIMITATIONS

SMMforensic cannot:

  • Read or inspect SMRAM contents.
  • Attribute an alert to a specific attacker.
  • Prove malicious intent.
  • Replace hardware attestation or TPM-based trust chains.

SMMforensic is intended as a forensic and detection aid, not a replacement
for secure boot, firmware verification, or hardware root-of-trust mechanisms.

INTENDED USE

SMMforensic is suitable for:

  • Firmware security research.
  • Incident response and forensics.
  • Detection of stealthy persistence mechanisms.
  • Baseline integrity monitoring.
  • Academic and experimental use.

LEGAL DISCLAIMER

This software is provided "AS IS", without warranty of any kind, express or
implied, including but not limited to the warranties of merchantability,
fitness for a particular purpose, and noninfringement.

The authors and contributors shall not be held liable for any damages,
loss of data, system instability, security incidents, or other issues
arising from the use or misuse of this software.

This tool is intended for defensive, forensic, and research purposes only.
Use of this software must comply with all applicable local, national, and
international laws and regulations.

By using this software, you acknowledge that you understand these terms
and accept full responsibility for its use.
