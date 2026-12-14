# Changelog

## 0.1.0

First release.

- `AttrEngineLive.Components`: `block/1` and `attr/1` render a resolved attribute set in
  display or edit mode; edit controls are chosen from each field's `data_config.type`.
- `AttrEngineLive.Resolve`: `for_block/4`, `for_attr/3` and `from_pg_context/3` turn
  AttrEngine cascade output into component assigns.
- `AttrEngineLive.Events`: parsers for the `ael-*` events and helpers that apply value and
  ui_config changes to plain maps. No database access.
- Requires `attr_engine ~> 0.6`.
