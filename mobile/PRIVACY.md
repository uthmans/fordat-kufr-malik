# Privacy notice — Kufr Malik Transit

Status: **ready for owner review**. The items marked TODO need the operator's own
details or decisions and must be completed before this is published or used in the
Google Play / Apple privacy forms.

## Who runs this
Operator: TODO (name and contact email or phone for privacy questions).

## What passengers see
Passengers need no account. They can see, for drivers who are on duty: name,
published business phone number, last reported location, direction, duty status,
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
TODO: state how long driver location history and sessions are kept and how a driver
can ask for deletion (check the backend's operational logs before filling this in).

## Contact and changes
TODO: contact route. Material changes will be reflected in this file.
