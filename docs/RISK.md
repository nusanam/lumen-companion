# Hazard log (starter, ISO 14971 style)

Practice artifact. Severity and probability are placeholders until a clinician reviews them.

| ID | Hazard | Possible harm | Control (requirement) | Verified by |
|---|---|---|---|---|
| HAZ-01 | Corrupt packet shown as a real reading | False reassurance or false alarm | REQ-PKT-02, REQ-PKT-03 | packet_decoder_test |
| HAZ-02 | "No lock" shown as 0 bpm | Parent panics, or learns to ignore the app | REQ-PKT-04 | packet_decoder_test |
| HAZ-03 | Mother's pulse shown as baby's heart rate | **False reassurance during fetal distress** | REQ-PKT-05 | packet_decoder_test, simulator_test |
| HAZ-04 | Duplicate readings stored | Inflated movement counts hide reduced movement | REQ-SES-01, REQ-SES-02 | session_buffer_test |
| HAZ-05 | Missing data looks like complete data | Gap in monitoring goes unnoticed | REQ-SES-03, REQ-SES-04, REQ-BLE-02, REQ-BLE-04 | session_buffer_test (BLE: planned) |
| HAZ-06 | Unauthorized device reads health data | Privacy breach | REQ-BLE-03 | planned |
