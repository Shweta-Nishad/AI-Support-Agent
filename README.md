# AI-Powered Customer Support Agent

A Salesforce portfolio project combining Generative AI concepts (Einstein /
Agentforce), a record-triggered Flow, and a custom Lightning Web Component
chat portal for real-time case tracking.

## Screenshots

**AI chat widget creating a case automatically:**
![AI support chat](docs/screenshots/ai-support-chat.png)

**Escalated case — negative sentiment, Critical priority, reassigned to Tier 2 Support:**
![Escalated case](docs/screenshots/case-escalated.png)

**Standard case — positive sentiment, no escalation, owner unchanged:**
![Standard case](docs/screenshots/case-standard.png)

**Record-triggered Flow — sentiment analysis, decision, and routing:**
![Flow Builder canvas](docs/screenshots/flow-builder.png)

## Architecture

```
Customer message (LWC chat)
        │
        ▼
CaseSentimentController.processMessage()  ───► CaseSentimentAnalyzer.analyze()
        │                                              │
        │                                     sentiment / urgency / escalation
        ▼
Case created or updated  ──►  Record-Triggered Flow (Case_Sentiment_Routing)
        │
        ├─ Negative + urgent  ──►  Reassign to Tier 2 queue + email alert
        └─ Otherwise          ──►  Fields updated, case stays in current queue
```

**Why a rule-based analyzer first:** `CaseSentimentAnalyzer.cls` ships with a
fast, dependency-free scoring engine (keyword + punctuation signal based) so
the whole pipeline works the moment you deploy it, with zero external setup.
A clearly marked extension point in the same class shows exactly how to swap
in a real Einstein Prompt Template call once Prompt Builder is configured —
see `docs/prompt_template_setup.md`.

## What's included

| Component | Purpose |
|---|---|
| `CaseSentimentAnalyzer.cls` | `@InvocableMethod` — analyzes text, returns sentiment, urgency, escalation flag, AI priority |
| `CaseSentimentController.cls` | `@AuraEnabled` controller behind the chat widget and case tracker |
| `aiSupportChat` (LWC) | Customer-facing chat widget; auto-creates a Case when sentiment is negative |
| `myCaseTracker` (LWC) | Real-time table of the logged-in customer's cases, with status/priority/escalation |
| `Case_Sentiment_Routing.flow-meta.xml` | Record-triggered Flow calling the Apex action and routing escalations |
| `Sentiment_Score__c`, `AI_Priority__c`, `Needs_Escalation__c` | Custom fields on Case |
| `AI_Support_Agent_Access.permissionset-meta.xml` | Grants field-level security for the AI fields plus Case object access |
| `Tier_2_Support.queue-meta.xml` | Escalation queue, looked up automatically by the Flow |
| Full Apex test coverage | `CaseSentimentAnalyzerTest.cls`, `CaseSentimentControllerTest.cls` |
| LWC Jest tests | `__tests__` folders under each component |

## Setup: Scratch Org + Deployment

```bash
# 1. Authenticate to your Dev Hub (one-time)
sf org login web --set-default-dev-hub --alias DevHub

# 2. Create a scratch org
sf org create scratch --edition developer --alias ai-support-agent --set-default --target-dev-hub DevHub --duration-days 30

# 3. Push source
sf project deploy start --source-dir force-app

# 4. Assign the permission set (needed before running Apex tests or using the LWCs —
#    see "Manual setup steps" below for why)
sf org assign permset --name AI_Support_Agent_Access

# 5. Run Apex tests
sf apex run test --code-coverage --result-format human --wait 10

# 6. Assign yourself the standard System Administrator permission (if needed)
sf org assign permset --name YourPermSetName

# 7. Open the org
sf org open
```

If you don't yet have a `config/project-scratch-def.json`, generate one from
Setup -> scratch org definition, or create a minimal one:

```json
{
  "orgName": "AI Support Agent Dev",
  "edition": "Developer",
  "features": ["EnableSetPasswordInApi"],
  "settings": {
    "lightningExperienceSettings": { "enableS1DesktopEnabled": true }
  }
}
```

## Manual setup steps (things metadata can't fully automate)

1. **Assign the permission set** (required — custom fields deployed via metadata API don't get field-level security automatically the way Setup UI does):
```bash
   sf org assign permset --name AI_Support_Agent_Access
```
   Run this for your own admin user right after deploying, and again for any test/portal user who needs to see the AI fields.
2. **Tier 2 Queue**: ships as deployable metadata
   (`queues/Tier_2_Support.queue-meta.xml`) — no manual creation needed. The
   Flow looks it up automatically by `DeveloperName = Tier_2_Support`. After
   deploying, just go to Setup -> Queues -> **Tier 2 Support** and add
   yourself (or a test user) as a member, so escalated cases have someone to
   land on.
3. **Activate the Flow**: it deploys as `Draft` on purpose so you can review
   the logic in Flow Builder first. Open it, click through each element,
   then **Activate**.
4. **Page layout**: add `Sentiment_Score__c`, `AI_Priority__c`, and
   `Needs_Escalation__c` to the Case page layout so agents can see them.
5. **Experience Cloud site** (for the customer-facing portal): add
   `aiSupportChat` and `myCaseTracker` to a page in Experience Builder. Pass
   the logged-in user's Contact Id into `myCaseTracker`'s `recordId` property
   (e.g. via the page's Contact context, or a Formula-based binding). Assign
   the `AI_Support_Agent_Access` permission set to the portal profile/permission
   set group as well.
6. **Optional Einstein Sentiment / Prompt Builder**: see
   `docs/prompt_template_setup.md` if you want to swap the rule-based
   analyzer for a real generative model call.

## Dashboard ideas (Phase 4)

Once you have a few dozen test cases in the org, build a Service Cloud
dashboard with:
- Cases by Sentiment (donut/pie chart) — group by `AI_Priority__c` or a
  derived sentiment field.
- Average time-to-close for `Needs_Escalation__c = true` vs `false`.
- Escalation rate over time (cases created per week where escalated).

## Version control workflow

```bash
git init
git add .
git commit -m "Initial commit: AI-powered support agent (Apex, Flow, LWC)"
git branch -M main
git remote add origin https://github.com/<your-username>/ai-support-agent.git
git push -u origin main
```

Suggested branching for a "simulated enterprise pipeline": create feature
branches per phase (`feature/sentiment-engine`, `feature/chat-lwc`,
`feature/flow-routing`), open pull requests into `main`, and use
`sf project deploy start --source-dir force-app --dry-run` before merging as
a lightweight CI check.

## Project structure

```
AI-Support-Agent/
├── force-app/main/default/
│   ├── classes/
│   │   ├── CaseSentimentAnalyzer.cls(+ -meta.xml, + Test)
│   │   └── CaseSentimentController.cls (+ -meta.xml, + Test)
│   ├── lwc/
│   │   ├── aiSupportChat/
│   │   └── myCaseTracker/
│   ├── objects/Case/fields/
│   │   ├── Sentiment_Score__c.field-meta.xml
│   │   ├── AI_Priority__c.field-meta.xml
│   │   └── Needs_Escalation__c.field-meta.xml
│   ├── flows/
│   │   └── Case_Sentiment_Routing.flow-meta.xml
│   ├── permissionsets/
│   │   └── AI_Support_Agent_Access.permissionset-meta.xml
│   └── queues/
│       └── Tier_2_Support.queue-meta.xml
├── docs/
│ ├── prompt_template_setup.md
│ └── screenshots/
│ ├── ai-support-chat.png
│ ├── case-escalated.png
│ ├── case-standard.png
│ └── flow-builder.png
├── sfdx-project.json
└── README.md
```
