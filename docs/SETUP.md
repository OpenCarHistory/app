# Getting started on GitHub Free

## Option 1 · New repository with GitHub CLI

On a Mac with Homebrew, install GitHub CLI if necessary with `brew install gh`. Open a terminal in the unpacked folder, outside any repository. Replace ACCOUNT with your personal GitHub username. The script creates a **public** repository and tries to enable Pages. Do not create a repository beforehand.

```bash
gh auth login --hostname github.com --web --git-protocol https --scopes workflow
bash tools/publish.sh ACCOUNT opencarhistory
```

The script refuses a different account or a repository that already exists. It versions only the files named in [the list of published files](../tools/published_files.txt) and leaves out anything else in the folder, such as a private document. When you add a file to the project, add it to that list: `tools/check.sh` fails if a tracked file is missing from it. The login command is unnecessary if the active account is already allowed to publish workflows. If something fails after the repository is created, do not rerun the script from scratch. Check `git status`, `git remote -v` and the repository page. If only the push is missing, run `gh auth setup-git`, then `git push -u origin main`.

## Option 2 · Repository created on the site

On [GitHub](https://github.com/new), choose the owner and create an empty public repository named opencarhistory or app. Do not initialise a README, .gitignore or licence. Unpack the archive, then open the terminal at the root containing pubspec.yaml. With Git authenticated and allowed to publish workflows, replace OWNER and REPOSITORY in the following command.

```bash
git init -b main
git add .github .gitignore AGENTS.md CONTRIBUTING.md LICENSE README.md SECURITY.md assets docs lib pubspec.yaml pubspec.lock test tools web
git commit -m "Initialise the Flutter comparison tool and ADEME data"
git remote add origin https://github.com/OWNER/REPOSITORY.git
git push -u origin main
```

If the repository is already initialised, clone it first. Compare the existing files before adding the project, including .github and .gitignore. Never force a push.

## Publishing

Pull requests and updates to main only run the checks. Nothing goes online until someone starts the workflow by hand. The [browser checks](LIVRAISON.md#browser-checks-in-verify) included in `verify` only support a repository named `app`.

1. In Settings → Pages, check that the source is GitHub Actions.
2. Open Actions → Vérification et Pages → Run workflow, keep the main branch and confirm. With GitHub CLI, run `gh workflow run pages.yml --ref main`.
3. Wait for `verify`, then `publish`, to succeed. A run on another branch only runs the checks.

Start a new run rather than re-running an old one. A re-run reuses the commit of the original run, so it can put an earlier version back online.

To roll back, revert the faulty changes on main through a pull request, then start the workflow by hand again. Merging the revert does not change the site by itself. The [release page](LIVRAISON.md#returning-to-the-last-verified-version) gives the full procedure, including offline copies.

The expected address is https://OWNER.github.io/REPOSITORY/ once the deployment succeeds. The repository name automatically determines the build's base path. No permanent server, bank card or custom domain is required.

## Codex Cloud

In the [connector's GitHub settings](https://github.com/apps/chatgpt-codex-connector/installations/select_target), choose the account, keep the other repositories already authorised and add only this new repository. Put no token in the code or the chat.

On the Web or in the desktop app, open Codex, choose Cloud, then Create environment. Suggested name: OpenCarHistory. Choose the repository and give the setup assistant this instruction.

> Use Linux x86_64 and the selected repository on main. Read AGENTS.md and README.md. From the repository root, run bash tools/setup.sh to install Flutter 3.50.4 in the cache, then bash tools/check.sh to check the catalogue, formatting, analysis, tests and Web compilation. Configure no secret or paid service. Limit the network to installation and check that the tests work offline. Report the steps that passed and any remaining error.

The download needs access to the Flutter distributions and Dart packages during setup. Allow several gigabytes of temporary space. Check the report, publish the environment so it can be reused, then select it from the phone. Codex usage depends on the ChatGPT plan, independently of the app being free to run.

[Codex Cloud documentation](https://learn.chatgpt.com/docs/environments/cloud-environments)

### Suggested first task

> Read AGENTS.md. Open a branch to integrate the 2014 ADEME archive while keeping the 2015 coverage. Document the licence, check the file's columns and checksum, keep useful duplicates and state the source of each result. Add tests for matching and missing fields. No paid API and no personal data. Run bash tools/check.sh and prepare a pull request with the results, without merging.
