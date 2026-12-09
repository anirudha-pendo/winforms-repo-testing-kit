# Init prompt for a new cloud agent

Start a Cursor / Grok Build cloud agent on this repository
([anirudha-pendo/winforms-repo-testing-kit](https://github.com/anirudha-pendo/winforms-repo-testing-kit))
and paste the prompt below as the first message. Nothing needs to be uploaded: the Pendo SDK restores from
Pendo's public JFrog feed (`pendo-desktop-nuget-release`).

To test another branch, change `e2e/install-and-track-events` in step 1.

```text
Read gymcim-winforms-cloud/GUIDE.md in this repo and follow it exactly.

1. Set up and run the Gymcim WinForms app from
   https://github.com/anirudha-pendo/Gymcim-WinForms-WebView on branch e2e/install-and-track-events,
   with the Pendo SDK from Pendo's JFrog feed
   (export GYMCIM_BRANCH=<branch> and run gymcim-winforms-cloud/scripts/run-all.sh, as in section 2).
2. When the login window is up on the desktop (display :1), tell me so I can open the Desktop panel.
3. Sign in as the Ironworks admin (scripts/login.sh) and use the app like a real user, in the order from
   the guide's "Data dependencies" section: create a schedule, add an exercise, create a customer,
   search customers, add a body measurement, edit the customer, then try the delete flows and the
   Settings screens. Take a screenshot before each click so you hit the right spot.
4. Skip the wrong-password login until the very end (it freezes the app under Wine), and skip the
   Fitness guide (WebView2 does not work on Linux).
5. Finish with the event checklist table from section 5: for each event, say whether it fired and list
   its properties from /tmp/pendo-events.log. Include any SendFailed lines from /tmp/pendo-diag.log
   and errors from /tmp/gymcim-errors.log, and keep app bugs separate from Linux/Wine limitations.
6. End with this link so I can check the raw events in Pendo:
   https://app.pendo-dev.pendo-dev.com/s/6232945718460416/admin/app/5488059650146304?tab=details

Do not commit or push anything to the Gymcim repo.
```

## Notes

- Raw events for the branch's API key are on the Pendo admin page (you need to sign in to Pendo):
  [app.pendo-dev.pendo-dev.com, Gymcim app details](https://app.pendo-dev.pendo-dev.com/s/6232945718460416/admin/app/5488059650146304?tab=details).
  Events show up a few minutes after the SDK sends them (it sends about every 2 minutes).

- The first run takes several minutes (it installs SQL Server and Wine). Relaunching afterwards takes seconds.
- Open the **Desktop** panel in the agent view once the agent says the login window is up. If it only shows a
  spinner, close it and open it again.
- For a quick check instead of the full event test, replace step 3 with: "Sign in, open Customers, add one
  customer, and show me the Pendo events it produced."
- To test an unreleased Pendo SDK build, upload its `.nupkg` files to the chat and add: "Use the .nupkg files
  I uploaded instead of the JFrog feed."
