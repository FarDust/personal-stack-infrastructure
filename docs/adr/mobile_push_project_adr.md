# ADR: isolated unbilled mobile notification project

Status: proposed; source and mocked checks are separate from an applied project.

## Context

A private Android reporting application must receive a notification after a real
report publication while its UI is closed. A local alarm or a foreground refresh
does not establish delivery of a newly published report. Financial figures stay
in the authenticated private API; notification content is generic with an opaque
report ID.

Firebase cannot be detached once added to an existing Google project. Attach it
only to a dedicated project rather than changing the shared infrastructure
project. Firebase Cloud Messaging is a no-cost product on the Spark plan. Linking
a billing account would move a Firebase project to Blaze; this module has no
billing-account input and creates no paid product resources.

## Decision

`mobile_push` is a sensitive optional workspace object, null by default. When
enabled it creates one isolated Google project, Firebase attachment, exact Android
app registration and the management/messaging/installations APIs. Each explicitly
named existing sender gets an additive project custom role containing only
`cloudmessaging.messages.create`. No service-account key, user credential,
workload-federation realm, new public route, database, bucket or hosting resource
is created.

HashiCorp/Google's first-party `google-beta` provider 7.46.1 owns the Firebase
resource lifecycle; it satisfies the reputable-provider adoption criterion and
uses the MPL-2.0 provider licence. The stable Google provider 7.46.1 does not
advertise these Firebase resources in its schema. The Android configuration is
public application configuration, not server authentication. Keep its output
sensitive because it contains private deployment identifiers; decode directly
into the ignored Android build input rather than printing it or committing it.

The initial dispatcher may use the operator's existing approved ADC on the
existing report-generation host. This grants no runtime credential to the APK.
It does not authorize moving a shared credential into an application container.
The dormant workload-federation realm retains its separate production gates.

## Alternatives

- Attach Firebase to the shared project: rejected because attachment cannot be
  removed and would couple notification lifecycle to unrelated infrastructure.
- A local periodic alarm: rejected as proof of a new report; it can only remind.
- A new service-account key: rejected; approved ADC or a separately approved
  managed identity owns server authentication.
- Firebase App Distribution: not used; APK hosting follows the private
  application's existing distribution policy independently of notification
  transport.

## Consequences and rollback

Provisioning requires existing project-creation privileges. An IAM denial is a
real failure; this module does not grant its executor new privileges. Review a
full HCP plan for this exact revision and confirm only the expected additions,
no billing association, no replacements/deletes and zero added recurring cost.
Protect the project, Firebase attachment and Android app from accidental destroy.
Operational rollback stops dispatch and revokes the exact sender member; retain
the registration and any delivery evidence. Deleting project or app data is a
separate explicit action rather than an automatic rollback.

## Verification

Run formatting, provider validation and `tests/mobile_push.tftest.hcl`; tests
check no billing account, API allowlist, exact message-only grants, wildcard
rejection and public-principal denial. An applied project additionally requires
readback of billing disabled, enabled API allowlist, exact app package, IAM role
and a real FCM send/receipt. Provider acceptance does not prove phone receipt or
report reading. Force-stop, disabled notifications and Android Private Space
remain platform limits; the in-app history remains the source of reports.

The cost coverage guard treats Firebase project/app registration and additive
repository IAM membership as known no-monthly-charge administrative resources.
The latter was already present before this change. Other unsupported resource
types still fail the guard. Infracost's HCL approximation includes unsupported
Firebase registration nodes even when conditional configuration is disabled;
the full Terraform plan remains authoritative for the resource scope. Both the
public zero-usage fixture and nonzero usage fixture must pass the same guard.

## Official sources

- [Firebase Terraform setup](https://firebase.google.com/docs/projects/terraform/get-started)
- [Firebase pricing plans](https://firebase.google.com/docs/projects/billing/firebase-pricing-plans)
- [Firebase project resource](https://registry.terraform.io/providers/hashicorp/google-beta/latest/docs/resources/firebase_project)
- [FCM permission](https://firebase.google.com/docs/projects/iam/permissions)
