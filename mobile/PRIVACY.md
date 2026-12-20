# Privacy notice — Kufr Malik Transit

Status: **ready for owner review** before it is published or used in the Google Play /
Apple privacy forms. Items marked TODO still need the operator's decision.

## Who runs this
Operator: Uthman Salama.

Privacy questions or requests: open an issue at
https://github.com/uthmans/fordat-kufr-malik/issues (do not post personal details
there; say you want to be contacted and the operator will arrange a private reply).
Drivers can also ask the operator directly.

## What passengers see
Passengers need no account. They can see, for drivers who are on duty: name,
business phone number (stored in the backend directory, not in the app), last reported location, direction, duty status,
seat count and announcements. The latest report may remain as a labelled
"last seen" report after updates stop. Going off duty clears precise coordinates.
If a driver's phone is offline, an off-duty report may not reach the server.

## What drivers share
Drivers choose to start location sharing; GPS stays off until they do. Location
(including in the background while a shift is active), name, phone, duty and seat
data are published to the shared backend (Supabase) so passengers can see them.

## Sign-in and device data
Drivers sign in with a private PIN sent to the app's authentication endpoint, which
stores only hashed PINs. The app keeps an opaque session token in the phone's secure
storage. Optional device unlock uses the phone's own biometric/screen-lock check;
the app never receives fingerprints, face data or the screen-lock code.

## Data kept on the device only
Passenger reservation names, local requests and trip archives stay on the phone.
Choosing WhatsApp opens a prepared message; sending it shares its content with
WhatsApp and the chosen driver. Choosing Call opens the phone dialler.

## Third parties
Supabase (hosting and database), WhatsApp (only when the user sends a message), and
the phone operating system's location services.

## Retention and deletion
- Location and status: the backend keeps only each driver's **latest** report (one row
  per driver). There is no location history table. Each new report replaces the last,
  and going off duty clears the coordinates.
- Sign-in sessions last up to 90 days and are deleted about a day after they expire.
  Failed-login counters are deleted after a day.
- Phone numbers are kept in the driver directory until the driver is removed.
- Supabase may keep its own request logs under its plan terms. TODO: operator to confirm
  the log retention shown in the Supabase dashboard.
- Deletion: a driver asks the operator to be removed. The operator then deletes that
  driver's directory entry, credentials and latest report.

## Contact and changes
Material changes will be reflected in this file.
