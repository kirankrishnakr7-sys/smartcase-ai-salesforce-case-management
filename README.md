# SmartCase AI – Salesforce Case Management

A Salesforce Service Cloud proof of concept that analyzes Cases with Prompt Builder, retrieves published Knowledge and closed Case resolutions, drafts customer responses, and processes incoming customer replies. It also includes an LWC email composer that sends through the Gmail API using a Salesforce Named Credential.

## Included

- Apex search services and AI response parsers
- Apex test classes (added; execution in a Salesforce org is still required)
- SmartCase AI Case Analysis and Customer Reply Processing Flows
- Prompt Builder templates and Lightning Types
- `smartCaseEmailComposer` LWC and Jest tests
- Case AI Analysis custom object and relevant Case/Knowledge custom fields
- Gmail External Auth Provider, External Credential, Named Credential and permission set metadata

## Requirements and deployment notes

1. Use a Dev Hub-enabled Salesforce org and Salesforce CLI.
2. Create a Scratch Org using `config/project-scratch-def.json`. Knowledge and Prompt Builder/Generative AI availability depends on the Dev Hub org, edition and current Salesforce feature entitlements. Verify support before relying on a scratch org deployment.
3. Enable and configure Salesforce Knowledge, then publish test Knowledge articles.
4. Configure the Gmail OAuth client, callback URL, scopes, External Credential principal and Named Credential in the target org. Do not commit OAuth client secrets or tokens.
5. Assign the `SmartCase_Gmail_Integration` permission set and authenticate the External Credential principal.
6. The Apex email sender uses `UserInfo.getUserEmail()`; set the Salesforce user's email to the same Gmail account authenticated by the Named Credential.
7. Review Flow activation after deployment. FlowDefinition metadata can preserve activation in some deployments, but verify each Flow in Setup.

## Commands

```bash
sf org login web --set-default-dev-hub --alias DevHub
sf org create scratch --definition-file config/project-scratch-def.json --alias SmartCaseScratch --duration-days 7 --set-default
sf project deploy start --manifest manifest/package.xml --target-org SmartCaseScratch
sf apex run test --target-org SmartCaseScratch --test-level RunLocalTests --wait 30
```

If the manifest deployment fails because a feature-specific metadata type is unsupported, deploy the core Apex/LWC/custom-object metadata first, then configure the unsupported Prompt Builder, Knowledge or Gmail components manually in the target org.

## Known limitations

- This is a proof of concept, not a production-ready managed package.
- Gmail API sends use MIME headers and Salesforce Case threading identifiers; Gmail API `threadId` continuity is not explicitly supplied by the current implementation.
- The reply-processing Flow marks the Case for review; human resolution/closure remains a business-user action.
- The Knowledge search test covers blank-input behavior; a full Knowledge article test requires a published Knowledge test fixture in an org with Knowledge enabled.
- Apex and Jest tests have been authored but have not been executed in this environment. Run them in the target Salesforce org/project before treating the build as validated.
