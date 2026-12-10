# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Test.Signals do
  @moduledoc "The signal the fixture resource emits and listens for."
  use Ash.Signals

  signals do
    signal :widget_created do
      argument :widget_id, :uuid, allow_nil?: false
    end
  end
end
