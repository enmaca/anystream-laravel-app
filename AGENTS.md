# Repository Guidelines

## Purpose & Scope
- This repository contains Laravel application code for the Uxmal skeleton app.
- `uxmaltech/collab-architecture` is the root of UxmalTech technology canon (`architecture-rules`).
- Repository canon artifacts MUST live in `resources/architecture/**/*` as mandatory local canon (`business-rules`).
- Canon content and governance MUST follow `uxmaltech/collab-architecture`.

## Project Structure & Module Organization
- `app/Domains/`: domain modules auto-registered for routes and CBQ handlers.
- `app/Http/Controllers/RootController.php`: root master layout rendering.
- `app/Services/UxmalSkeletonAppService.php`: side menu and top bar registration.
- `resources/js/app.js`: backoffice UI bootstrap.
- `resources/architecture/`: local canonical architecture artifacts (`ADR`, `CN`, `PAT`, `AP`, `UIC`) for this repository.
- `routes/web.php`: root route.
- `tests/`: Pest test suites.

## Build, Test, and Development Commands
- `composer install` and `npm install`: install dependencies.
- `php artisan migrate`: run DB migrations.
- `php artisan serve --port=8000`: run local app server.
- `npm run dev`: run Vite dev server.
- `php artisan uxmaltech:cbq-daemon --broker=default`: run CBQ daemon when commands/queries are used.
- `./vendor/bin/pest`: run tests.

## Coding Style & Naming Conventions
- Follow PSR-12 for PHP (4-space indentation).
- Domain classes use StudlyCase; Blade views use kebab-case.
- Keep modules small and domain-oriented inside `app/Domains`.

## Canon Generation Rules (Collab Architecture Alignment)
- Canon artifacts for this repository MUST be created/updated under `resources/architecture/**/*`.
- Global technology rules (`architecture-rules`) MUST come from `uxmaltech/collab-architecture`.
- Local repository rules (`business-rules`) are mandatory and MUST be documented in `resources/architecture/**/*`.
- `uxmaltech/collab-architecture` is the governing source of rules, schemas, naming, and review process for canon.
- If a reusable cross-repository rule is not in `collab-architecture`, it MUST NOT be treated as approved global canon.
- Architecture-impacting work in this repo MUST include a canon update aligned with `collab-architecture` governance.
- Canon text MUST be enforceable (`MUST`, `SHALL`, `MUST NOT`) and testable.
- Avoid duplicate canon entries; update existing entries when a rule already exists.

## Canon Delivery Workflow (Required)
1. Identify impacted domains, constraints, and contracts before coding.
2. Check existing canon entries in `uxmaltech/collab-architecture` first.
3. Create or update repository canon artifacts in `resources/architecture/**/*` (`ADR`, `CN`, `PAT`, `AP`, `UIC`) with explicit `status` and `version`.
4. Add source traceability to implementation evidence (`code`, `tests`, and `doc/history` when applicable).
5. Ensure issue/PR acceptance criteria explicitly require canonical deliverables and traceability.
6. Follow `uxmaltech/collab-architecture/governance/**/*` review process before considering architecture work complete.

## Documentation Boundaries
- `doc/history/**/*` is for temporary investigation, execution logs, and migration notes.
- Cross-session reusable architecture decisions in this repo MUST be recorded in `resources/architecture/**/*` and aligned to `uxmaltech/collab-architecture`.
- Do not use ad-hoc docs as substitutes for canonical architecture decisions.
