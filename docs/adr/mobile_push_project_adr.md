# ADR: isolated unbilled mobile notification project

Status: proposed; source and mocked checks are separate from an applied project.

## Context

An Android application needs a notification channel that can reach the device
while its UI is closed. The infrastructure provisions the channel and leaves
message content and application data access to its consumer.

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

Senders use the approved runtime identity assigned to them. The application
registration output configures the client and carries no sender credential.

## Alternatives

- Attach Firebase to the shared project: rejected because attachment cannot be
  removed and would couple notification lifecycle to unrelated infrastructure.
- A local periodic alarm cannot verify delivery from a server.
- A new service-account key: rejected; approved ADC or a separately approved
  managed identity owns server authentication.
- Firebase App Distribution addresses packaging and distribution. This module
  provisions message delivery.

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

Greenfield project and initial API creation use the stable Google provider,
passed from a dedicated root `google.bootstrap` configuration with
`user_project_override = false`. Both `google_project` and
`google_project_service` are supported by that provider. Firebase registration
and Android app resources retain the beta provider with project-scoped quota
checks. This preserves the actual credential source and narrow project scope
without requiring an alias inside the child module or declaring the same
provider source under duplicate local names. The module receives explicit
`google` and `google-beta` mappings; the existing Firebase management API address
is retained. Service Usage is enabled through the bootstrap provider, and Firebase
registration waits for both management and Service Usage APIs. The IAM API is
enabled the same way, after Service Usage, and the custom sender role waits for
it, because the role is created inside the new project. This ordering is
not proof that the caller can provision a new unbilled project. Recheck the full
plan and initial API permissions without adding billing or broad privileges.

Keep `auto_create_network = true` on the new project. The name is misleading: with
`false`, Google provider 7.46.1 enables `compute.googleapis.com` after it creates
the project and then deletes the default network
([source](https://github.com/hashicorp/terraform-provider-google/blob/v7.46.1/google/services/resourcemanager/resource_google_project.go)).
That enables an API outside the allowlist, and Compute needs a billing account,
which this project does not have. A failure there leaves a tainted project that
`prevent_destroy` then blocks from replacement. Google creates the default network
when the Compute API is enabled, so a project that never enables Compute has none.
This replaces the earlier decision to set `false`.

If someone enables Compute later, a default network appears. An inherited
`constraints/compute.skipDefaultNetworkCreation` policy prevents that where the
project parent supports it; this module does not change organization policy. After
apply, read back that Compute is not in the enabled API list.

Run formatting, provider validation and `tests/mobile_push.tftest.hcl`; tests
check that Compute stays off, no billing account, API allowlist, exact message-only grants, wildcard
rejection and public-principal denial. An applied project additionally requires
readback of billing disabled, enabled API allowlist, exact app package, IAM role
and a real FCM send and device receipt. Verify delivery independently of
provider acceptance. Account for force-stop, disabled notifications and
Android Private Space in the device test.

The earlier bootstrap candidate required an alias inside the child module;
Terraform 1.16.3 ran its mock tests but standalone test validation failed with
[issue 28490](https://github.com/hashicorp/terraform/issues/28490). That candidate
is superseded by the stable/bootstrap provider split above. Keep the existing
plain `terraform validate` CI gate and run the complete `terraform test` suite
with unavailable ADC to verify that every provider path is mocked. Duplicate
requirements for one provider source under different local names are also
excluded: Terraform reports them as warnings. Root-consuming tests mock the
root bootstrap alias explicitly, while direct-module tests map the two default
provider configurations. No fixture duplicates production validation rules,
no assertions are removed, and no validation flags or CI gate are weakened.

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
- [Project default-network lifecycle](https://registry.terraform.io/providers/hashicorp/google/7.46.1/docs/resources/google_project)
