# <CONTEXT> Context Copilot Instructions

## Project Overview
- Laravel-oriented package consumed by a host app through `<CONTEXT>ServiceProvider`.
- Namespaces follow `enviaflores\<CONTEXT>\...`; controllers, queries, UI builders, and console commands live under `src/`.
- Key integrations:
  - `Uxmal\Backoffice` provides fluent UI builders (`Html`, `UI`, `SideMenu`, `MasterLayout`, etc.).
  - `Uxmal\Backend` exposes command/query registration attributes.

## Architecture Notes
- Service provider handles command/route registration, migration loading, and asset publishing from `resources/js/<package>`.
- Controllers extend `<CONTEXT>BaseController`, receive `MasterLayout`, and should remain thin (delegate fragments to `src/UI`).
- GridJS controllers use `Uxmal\Backoffice\UI\GridJS\Column`/`Pagination`; associated queries live in `src/Domains/<Domain>/Queries` and register as `qry.<package>.<domain>.<action>.v1`.
- Deterministic mocks reside in `src/Mocks/`; reuse them instead of hitting live data for scaffolding tasks.
- Console commands live in `src/Console/Commands`; follow `Command::SUCCESS`/`Command::FAILURE` return semantics.
- All docs except the root README belong in `doc/**/*.md`.

## Coding Guidelines
- Follow PSR-12/PSR-4. Use typed parameters/returns/properties and keep docblocks/comments in English.
- Compose layouts with fluent builders (`Html::divFlex()`, `UI::icon()->ri(...)`, etc.).
- Keep controllers lean; extract repeated UI sections into dedicated helper classes under `src/UI`.
- Every CBQ (`qry.*`, `cmd.*`) requires OpenAPI PHP attributes covering path, params, body, and responses. Keep `openapi.json` in sync.
- GridJS queries should apply filtering/sorting/pagination in memory and return `['rows' => [...], 'count' => <total>]`.
- Align each `UI::gridJS('<grid-id>')` with `NamedRoute::make(..., ['extension' => 'gridjs'])` and the matching JS asset.
- Wrap optional dependencies with `class_exists`/`app()->bound()` before resolving them.
- Prefer `DremioOdbcNative` for ODBC access; handle exceptions gracefully.
- Register controllers in routes via class references and explicit route names for menu integration.

## Testing & Tooling
- Target PHP 8.3/8.4. Run `vendor/bin/phpunit` (prefer `--coverage-text`) and `vendor/bin/pint`.
- Use Laravel Testbench patterns for container setup; mock external integrations.
- Record executed commands (tests, linters, make targets) in each PR.

## Front-end Assets
- Only publish plain JS under `resources/js/<package>`. Reference them with `$layout->viteAsset('resources/js/<package>/<file>.js');`.
- Helpers in `resources/js/<package>/lib/` must expose placeholders for expected Backoffice UI events (livewire dispatch, click handlers, etc.) and document reload behaviour (e.g., `dispatch('reloadDatatable', ...)`).
- Unless otherwise specified, provide deterministic mock data for UI demos (GridJS, tables, etc.).
- Update the service provider’s publish map when adding new assets.

## Documentation Expectations
- Update README/docs when introducing new services, commands, routes, or helpers.
- Add descriptive docblocks for public APIs, especially those with complex payloads or thrown exceptions.

## Reference Playbooks
Always consult the relevant `.github/instructions/*.instructions.md` file before editing a component. The key guides are grouped below.

### General & Backend
- General Guidance — `general.instructions.md`
- CBQ Queries — `backend-cbq.query.instructions.md`
- CBQ Commands — `backend-cbq.command.instructions.md`

### Backoffice UI Components
- Accordion — `backoffice-ui.Accordion.instructions.md`
- Alert — `backoffice-ui.Alert.instructions.md`
- Badge — `backoffice-ui.Badge.instructions.md`
- Breadcrumb — `backoffice-ui.Breadcrumb.instructions.md`
- Card — `backoffice-ui.Card.instructions.md`
- CodeFlask — `backoffice-ui.CodeFlask.instructions.md`
- Cropper — `backoffice-ui.Cropper.instructions.md`
- Dropdown — `backoffice-ui.Dropdown.instructions.md`
- Form Dropzone — `backoffice-ui.FormDropzone.instructions.md`
- Form Buttons — `backoffice-ui.FormButton.instructions.md`
- Form Checkbox — `backoffice-ui.FormCheckbox.instructions.md`
- Form Color Picker — `backoffice-ui.FormColorPicker.instructions.md`
- Form Date — `backoffice-ui.FormDate.instructions.md`
- Form Make — `backoffice-ui.FormMake.instructions.md`
- Form Password — `backoffice-ui.FormPassword.instructions.md`
- Form Radio — `backoffice-ui.FormRadio.instructions.md`
- Form Range — `backoffice-ui.FormRange.instructions.md`
- Form Switch — `backoffice-ui.FormSwitch.instructions.md`
- Form Text — `backoffice-ui.FormText.instructions.md`
- Form Textarea — `backoffice-ui.FormTextarea.instructions.md`
- Form Time — `backoffice-ui.FormTime.instructions.md`
- GridJS — `backoffice-ui.GridJS.instructions.md`
- Highlight — `backoffice-ui.Highlight.instructions.md`
- Html Anchor — `backoffice-ui.HtmlAnchor.instructions.md`
- Html Button — `backoffice-ui.HtmlButton.instructions.md`
- Html Div — `backoffice-ui.HtmlDiv.instructions.md`
- Html Div Col — `backoffice-ui.HtmlDivCol.instructions.md`
- Html Div Flex — `backoffice-ui.HtmlDivFlex.instructions.md`
- Html Div Row — `backoffice-ui.HtmlDivRow.instructions.md`
- Html Image — `backoffice-ui.HtmlImage.instructions.md`
- Html Li — `backoffice-ui.HtmlLi.instructions.md`
- Html Paragraph — `backoffice-ui.HtmlParagraph.instructions.md`
- Html Span — `backoffice-ui.HtmlSpan.instructions.md`
- Html Tag — `backoffice-ui.HtmlTag.instructions.md`
- Html TbCol — `backoffice-ui.HtmlTbCol.instructions.md`
- Icon — `backoffice-ui.Icon.instructions.md`
- Image Card — `backoffice-ui.ImageCard.instructions.md`
- List Group — `backoffice-ui.List.instructions.md`
- Modal — `backoffice-ui.Modal.instructions.md`
- Offcanvas — `backoffice-ui.Offcanvas.instructions.md`
- Popover — `backoffice-ui.Popover.instructions.md`
- Product Card — `backoffice-ui.ProductCard.instructions.md`
- Sortable Container — `backoffice-ui.SortableContainer.instructions.md`
- Swiper Slider — `backoffice-ui.SwiperSlider.instructions.md`
- Table — `backoffice-ui.Table.instructions.md`
- Table ListJS — `backoffice-ui.TableListJS.instructions.md`
- Tab — `backoffice-ui.Tab.instructions.md`
- Tooltip — `backoffice-ui.Tooltip.instructions.md`
- Wysiwyg — `backoffice-ui.Wysiwyg.instructions.md`

### Hybrix Modules
- Hybrix Cards — `backoffice-ui.HybrixCards.instructions.md`
- Hybrix Croppers — `backoffice-ui.HybrixCroppers.instructions.md`
- Hybrix Dropzones — `backoffice-ui.HybrixDropzones.instructions.md`
- Hybrix Fileponds — `backoffice-ui.HybrixFileponds.instructions.md`
- Hybrix Range Sliders — `backoffice-ui.HybrixRangeSliders.instructions.md`
- Hybrix Sortable Containers — `backoffice-ui.HybrixSortableContainers.instructions.md`

Review the matching playbook prior to implementation; each guide captures the current conventions, event wiring patterns, dataset expectations, and testing notes for that component.
