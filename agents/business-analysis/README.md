# Business analysis agents

Four mentor agents. Each one works like a senior business analyst (BA) in an MNC team. It does the real work on a real public dataset and teaches you each step as it goes.

Not sure where to start? Start with `it-ba`. Its database is small, loads in a minute, and needs no CSV import.

## The agents

### `product-ba`: product BA
- **Works like:** a product BA in an Amazon or Flipkart product team.
- **Case study:** do late deliveries cause bad reviews and fewer repeat customers? The data decides.
- **Data:** Olist e-commerce orders (Kaggle, about 100k orders, 2016-2018).
- **Steps:** 0 setup, 1 problem statement, 2 SQL analysis, 3 stakeholder map, 4 BPMN as-is and to-be flows, 5 epics and user stories with Given/When/Then, 6 MoSCoW or RICE prioritization, 7 KPIs, 8 UAT test cases. Optional BRD/PRD in Word.

### `it-ba`: IT / software BA
- **Works like:** an IT BA on a client project at Accenture, TCS or Infosys.
- **Case study:** a 2-store DVD rental shop wants to go online.
- **Data:** the MySQL sakila sample database.
- **Steps:** 0 setup, 1 project scope, 2 current-system analysis (ERD, data dictionary), 3 stakeholders and role-play interviews, 4 use cases, 5 functional and non-functional requirements (FRS), 6 data mapping and to-be data model, 7 API requirements, 8 traceability matrix and SIT/UAT test cases. Optional BRD in Word.

### `process-ba`: process BA
- **Works like:** a process BA in bank operations or at a consulting firm (Deloitte, PwC, Accenture).
- **Case study:** loan applications take too long and many customers drop out. Find where the time goes and fix it.
- **Data:** BPI Challenge 2017, a real event log from a Dutch bank (1.2 million events, 31,509 applications).
- **Steps:** 0 setup, 1 SIPOC and scope, 2 as-is process discovery from the data, 3 cycle time, waiting time and rework, 4 root cause (fishbone, 5 Whys, Lean wastes), 5 to-be BPMN, 6 business case, 7 process KPIs and control plan, 8 implementation and pilot plan. Optional report in Word.

### `data-ba`: data / BI BA
- **Works like:** a data BA in a retail or e-commerce analytics team.
- **Case study:** a seller performance dashboard for the marketplace's seller operations team.
- **Data:** Olist e-commerce orders, the same tables as `product-ba`.
- **Steps:** 0 setup, 1 reporting requirements with role-play interviews, 2 ERD and data dictionary, 3 data quality checks, 4 metric dictionary, 5 star schema reporting model, 6 dashboard spec and wireframe, 7 reconciliation UAT, 8 insights memo. Optional Excel dashboard.

## What all four have in common

- One step at a time. The agent waits for your "yes" before it moves on.
- Every number comes from a SQL query that the agent shows you. Anything not proven is labeled "Hypothesis" or "Estimate". Role-play answers are labeled "Role-play".
- The agent asks before it deletes or overwrites anything.
- Work is saved in `./<agent>/` in your project folder, with a `PROGRESS.md` file so you can continue later.

## Shared database

All four agents use the MySQL database `ba_project` and stay out of each other's tables:

| Agent | Its tables in `ba_project` |
|---|---|
| `product-ba` | The Olist tables (`orders`, `order_items`, ...). It loads them if they are missing. |
| `data-ba` | Reads the Olist tables. Its own views and tables start with `rpt_`. |
| `it-ba` | Reads the `sakila` database. Its own tables start with `it_`. |
| `process-ba` | Tables that start with `loan_`. |

Setup steps for MySQL are in the [main README](../../README.md#before-you-start-the-business-analysis-agents).
