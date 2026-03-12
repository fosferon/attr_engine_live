defmodule AttrEngineLive do
  @moduledoc """
  LiveView bridge for AttrEngine.

  Provides function components for rendering attribute sets in display
  and edit modes, with cascade-aware controls derived from AttrEngine's
  resolved metadata.

  ## Architecture

      AttrEngine              (cascade, locale, render — no Phoenix dependency)
          ↓
      AttrEngineLive          (this library — LiveView components)
          ↓
      Your application        (pages, routing, persistence — your opinions)

  AttrEngineLive takes the resolved output of AttrEngine's cascade and
  renders it as interactive LiveView components. It does NOT handle:

  - Database queries or persistence (that's your app)
  - Page layout, routing, or navigation (that's your app)
  - How you fetch or store blocks (that's your app)

  It DOES handle:

  - Rendering a resolved attribute in display or edit mode
  - Rendering a block (list of resolved attributes) with container wrapper
  - Deriving the correct edit widget from `data_config.type`
  - Emitting standardised events for value and ui_config changes
  """
end
