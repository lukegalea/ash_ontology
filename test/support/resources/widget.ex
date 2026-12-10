# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Test.Signals.Widget do
  @moduledoc """
  A minimal resource that emits `widget_created` from its create and listens
  for the same signal with a generic action.
  """
  use Ash.Resource,
    domain: AshOntology.Test.Domain,
    data_layer: Ash.DataLayer.Ets

  ets do
    private? true
  end

  actions do
    default_accept []

    create :create_with_signal do
      emit AshOntology.Test.Signals, :widget_created, fields: [widget_id: :id]
    end

    action :handle_widget_created do
      argument :signal, AshOntology.Test.Signals.WidgetCreated, allow_nil?: false

      run fn input, _context -> {:ok, input.arguments.signal} end
    end
  end

  attributes do
    uuid_primary_key :id
  end

  signals_in do
    from AshOntology.Test.Signals do
      on :widget_created, :handle_widget_created
    end
  end
end
