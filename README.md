# agent-ex

Open-source AI agents for coding-agent tools, sorted by field. Each agent is a portable [Agent Skill](https://agentskills.io/specification): a folder with one `SKILL.md` file. The same agent works in Kiro, Claude Code, Codex, Cursor, Gemini CLI, OpenCode, and other tools that read the Agent Skills standard.

Use an agent on its own, or as a subagent: a lead agent or your own orchestrator can hand it steps and get a structured report back.

## Fields

| Field | Agents | What they do |
|---|---|---|
| [Business analysis](agents/business-analysis/) | 5 | Mentor agents that run real business analyst (BA) case studies on public data, one step at a time, plus a lead agent that coordinates them |

Each new field gets its own folder under `agents/`.

## Business analysis agents

| Agent | Works like | Case study | Data |
|---|---|---|---|
| [`ba-lead`](agents/business-analysis/ba-lead/SKILL.md) | A lead BA | Picks the right agent, makes a learning plan, runs the others as subagents, reviews deliverables | Uses the team's work |
| [`product-ba`](agents/business-analysis/product-ba/SKILL.md) | A product BA at Amazon or Flipkart | Do late deliveries cause bad reviews and fewer repeat customers? | Olist e-commerce orders |
| [`it-ba`](agents/business-analysis/it-ba/SKILL.md) | An IT BA at Accenture or TCS | Take a DVD rental shop online | MySQL sakila |
| [`process-ba`](agents/business-analysis/process-ba/SKILL.md) | A process BA in bank operations or consulting | Why do loan applications take so long? | BPI Challenge 2017 bank event log |
| [`data-ba`](agents/business-analysis/data-ba/SKILL.md) | A data/BI BA in a retail analytics team | Seller performance dashboard | Olist e-commerce orders |

See the [business analysis README](agents/business-analysis/) for the steps and deliverables of each agent.

## How the agents work

- They work one step at a time and wait for your "yes" before the next step.
- They explain each step and each BA term, and adjust to your experience level.
- They use real public datasets in a local MySQL database. Every number comes from a SQL query that the agent shows you, so you can run it yourself.
- They save their work (Markdown, draw.io diagrams, Excel, Word) in a folder named after the agent, inside your project folder.
- They keep a `PROGRESS.md` file, so you can stop and continue later, even in a different tool.
- Inside each step they use the techniques from the [business-analysis-skills](https://github.com/45ck/business-analysis-skills) pack, which the installer adds for you (see "Companion skills").

## Install

You need bash (macOS, Linux, or Git Bash / WSL on Windows). The companion skill download also needs `curl` and `tar`.

```bash
git clone https://github.com/AbdulSadath77/agent-ex.git
cd agent-ex
./install.sh                             # for your user, in all projects
./install.sh --project ~/my-project      # or for one project only
./install.sh --field business-analysis   # only one field
./install.sh --no-companions             # skip the companion skill pack
./install.sh --companions-only           # only the companion skill pack
./install.sh --list                      # show the agents
./install.sh --uninstall                 # remove everything it installed (same flags apply)
```

The installer copies each agent into these folders:

| Folder | Read by |
|---|---|
| `.agents/skills/<agent>/` | Codex, Cursor, Gemini CLI, OpenCode and other Agent Skills tools |
| `.claude/skills/<agent>/` | Claude Code |
| `.claude/agents/<agent>.md` | Claude Code subagent that preloads the skill |
| `.kiro/skills/<agent>/` | Kiro |
| `.kiro/agents/<agent>.json` | Kiro custom agent that uses the skill as its instructions. Kiro can also start it as a subagent. |

It never overwrites or removes a skill or agent with the same name that did not come from this repo. It prints a "skip" line instead.

Using another tool? Copy the folder `agents/<field>/<agent>/` into that tool's skills folder.

## Use

Open an empty project folder, then start an agent:

- **Kiro:** pick the agent (for example `it-ba`) in the agent selector and type `start the case study`.
- **Claude Code:** type `/it-ba start the case study`.
- **Codex, Cursor, Gemini CLI and others:** ask `use the it-ba skill and start the case study`.

In a later session, type `continue`. Not sure which agent to pick? Start `ba-lead` and type `guide me`.

## Use the agents as subagents

Every case-study agent has a **subagent mode**. It turns on when another agent sends the request, or when you ask it to run steps without stopping. In this mode the agent:

- asks no questions and uses safe defaults (login path `ba`, output folder `./<agent>/`),
- runs only the steps it was given,
- never deletes or overwrites anything, and reports a blocker instead,
- ends with a fixed report that a lead agent can read:

```text
STATUS: done | partial | blocked
STEPS: <steps done>
FILES: <paths written>
KEY NUMBERS: <number> = <what it means> (<query file>)
ASSUMPTIONS: <defaults or guesses used>
BLOCKERS: <what stopped it, and the command or decision needed>
NEXT: <recommended next step>
```

Brief a subagent like this: `Subagent mode. Project folder: ~/ba-practice. MySQL login path: ba. Run it-ba steps 0 to 2. End with your report.`

`ba-lead` does this for you. It plans a round, asks you before it starts, runs the agents in a safe order (`product-ba` loads the shared Olist tables before `data-ba` uses them), checks that every file and query file in each report exists, and shows you one summary table. Run `ba-lead` in the main session: Claude Code subagents cannot start their own subagents, so the installer adds no Claude Code subagent for `ba-lead`.

## Companion skills

The business analysis agents use the 53 skills of [45ck/business-analysis-skills](https://github.com/45ck/business-analysis-skills) (MIT) inside their steps, for example `acceptance-criteria-writer` for user stories and `evidence-gap-review` for data findings. Each agent's `SKILL.md` has a table of which skill it uses in which step.

`./install.sh` installs that pack too, if the skills are not there yet:

- It downloads one pinned, reviewed commit (`4eedd98`), not the latest version.
- That pack's files have no standard Agent Skills header, and some tools skip skills without one. The installer adds a header (name, and a description built from the skill's own "Purpose" and "Use when" lines). It keeps the original text and adds the pack's `LICENSE` as `LICENSE.txt`.
- It keeps any skill with the same name that is already installed.
- `--uninstall` removes only the copies it installed.

If the pack is missing, the agents still work. They do the steps without it and offer to install it.

## Before you start the business analysis agents

1. Install a MySQL 8 server and client.
2. As MySQL root, create a practice user that can use only the practice databases:
   ```sql
   CREATE USER IF NOT EXISTS 'ba_learner'@'localhost' IDENTIFIED BY 'choose-a-password';
   GRANT ALL PRIVILEGES ON ba_project.* TO 'ba_learner'@'localhost';
   GRANT ALL PRIVILEGES ON sakila.* TO 'ba_learner'@'localhost';
   SET PERSIST local_infile = 1;                    -- lets the agents load CSV files
   SET PERSIST log_bin_trust_function_creators = 1; -- lets the practice user load sakila's triggers
   ```
3. Save the login in MySQL's encrypted login file. It asks for the password you chose:
   ```bash
   mysql_config_editor set --login-path=ba --host=localhost --user=ba_learner --password
   ```

The agents connect with `mysql --login-path=ba`. They never ask for your password.

Optional extras: a [draw.io](https://www.drawio.com/) MCP server for diagrams, the Kaggle MCP server or CLI for downloads, Python 3 with `python-docx` and `openpyxl` for Word and Excel files, and a SQL client such as DBeaver or MySQL Workbench. The agents fall back to plain files or manual steps when an extra is missing.

## Datasets

This repo does not include any data. Each agent downloads its dataset in Step 0.

| Dataset | Used by | License |
|---|---|---|
| [Olist, Brazilian E-Commerce Public Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) | `product-ba`, `data-ba` | CC BY-NC-SA 4.0: non-commercial use, with credit |
| [BPI Challenge 2017](https://doi.org/10.4121/uuid:5f3067df-f10b-45da-b98b-86ae4c7a310b), van Dongen, B. (2017), Eindhoven University of Technology | `process-ba` | 4TU General Terms of Use: cite the creator, non-commercial use only |
| [MySQL Sakila sample database](https://dev.mysql.com/doc/sakila/en/) | `it-ba` | BSD |

The agents put the right credit line in every deliverable they make.

## Repo structure

```text
agents/
  <field>/                 one folder per field, e.g. business-analysis
    README.md              the agents in this field
    <agent>/
      SKILL.md             the agent itself (Agent Skills format)
install.sh                 install, list and uninstall agents and companion skills
check.sh                   checks every agent and tests install.sh
LICENSE                    MIT
```

## Add an agent or a field

1. Create `agents/<field>/<agent>/SKILL.md`. Use lowercase letters, digits and hyphens for folder names. Agent names must be unique across all fields, because tools read skills from one flat folder.
2. Copy the header from an existing agent:
   - `name` is the folder name.
   - `description` is one line of up to 1,024 characters. It says what the agent does and when to use it.
   - Keep the `metadata.source` line. The installer uses it to recognise its own files.
   - Add `subagent: "no"` under `metadata` for a coordinator that starts other agents. It then gets no Claude Code subagent file.
3. Give the agent a "Subagent mode" section with the same report format, so lead agents can use it.
4. Add the agent to the field's README and to the tables above.
5. Run `./check.sh`. It must print "All checks passed".

## License

The agents and scripts are under the [MIT License](LICENSE). The companion skills keep their own MIT license from [45ck/business-analysis-skills](https://github.com/45ck/business-analysis-skills). The datasets have their own licenses (see above).
