# agent-ex

Open-source AI agents for real work, sorted by field. Each agent is a portable [Agent Skill](https://agentskills.io/specification): a folder with one `SKILL.md` file. The same agent works in Kiro, Claude Code, Codex, Cursor, Gemini CLI, OpenCode, and other tools that read the Agent Skills standard.

## Fields

| Field | Agents | What they do |
|---|---|---|
| [Business analysis](agents/business-analysis/) | 4 | Mentor agents that run real business analyst (BA) case studies on public data, one step at a time |

Each new field gets its own folder under `agents/`.

## Business analysis agents

| Agent | Works like | Case study | Data |
|---|---|---|---|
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

## Install

You need bash: macOS, Linux, or Git Bash / WSL on Windows.

```bash
git clone https://github.com/AbdulSadath77/agent-ex.git
cd agent-ex
./install.sh                          # for your user, in all projects
./install.sh --project ~/my-project   # or for one project only
./install.sh --field business-analysis   # only one field
./install.sh --list                   # show the agents
./install.sh --uninstall              # remove them again (same flags apply)
```

The installer copies each agent into these folders:

| Folder | Read by |
|---|---|
| `.agents/skills/<agent>/` | Codex, Cursor, Gemini CLI, OpenCode and other Agent Skills tools |
| `.claude/skills/<agent>/` | Claude Code |
| `.kiro/skills/<agent>/` | Kiro |
| `.kiro/agents/<agent>.json` | Kiro custom agent that uses the skill as its instructions |

It never overwrites or removes a skill or agent with the same name that did not come from this repo. It prints a "skip" line instead.

Using another tool? Copy the folder `agents/<field>/<agent>/` into that tool's skills folder.

## Use

Open an empty project folder, then:

- **Kiro:** pick the agent (for example `it-ba`) in the agent selector and type `start the case study`.
- **Claude Code:** type `/it-ba start the case study`.
- **Codex, Cursor, Gemini CLI and others:** ask `use the it-ba skill and start the case study`.

In a later session, type `continue`.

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
install.sh                 install, list and uninstall agents
check.sh                   checks every agent and tests install.sh
LICENSE                    MIT
```

## Add an agent or a field

1. Create `agents/<field>/<agent>/SKILL.md`. Use lowercase letters, digits and hyphens for folder names. Agent names must be unique across all fields, because tools read skills from one flat folder.
2. Copy the header from an existing agent:
   - `name` is the folder name.
   - `description` is one line of up to 1,024 characters. It says what the agent does and when to use it.
   - Keep the `metadata.source` line. The installer uses it to recognise its own files.
3. Add the agent to the field's README and to the tables above.
4. Run `./check.sh`. It must print "All checks passed".

## License

The agents and scripts are under the [MIT License](LICENSE). The datasets have their own licenses (see above).
