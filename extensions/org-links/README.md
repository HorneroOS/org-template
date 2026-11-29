# Organization Links (`org-links`)

A minimal PluginKit 4 extension for Hornero Shell showing how an organization can surface internal resource links in the bar and dashboard without forking or patching Hornero Shell.

## Customization

Edit the defaults in `manifest.json` or update them per user in **Control Center -> Extensions -> Organization Links**:

- `orgName`: Short label shown in the bar indicator.
- `portalHost`: Internal portal hostname.
- `docsHost`: Engineering/company handbook hostname.
- `helpdeskHost`: IT helpdesk hostname.

## Validation & Local Install

```bash
horneroctl plugin validate ./extensions/org-links
horneroctl plugin install-local ./extensions/org-links --dry-run
horneroctl plugin install-local ./extensions/org-links --yes
horneroctl plugin enable org-links --yes
```
