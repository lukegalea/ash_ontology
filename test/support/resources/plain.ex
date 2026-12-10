# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Test.Plain.Thing do
  @moduledoc """
  An owned resource: its rows come from its own table, it declares a write the
  generator projects as an effect, and a pack recipe matches its `open`
  action.
  """

  use Ash.Resource,
    domain: AshOntology.Test.Domain,
    data_layer: Ash.DataLayer.Ets

  ets do
    private? true
  end

  actions do
    defaults [:read, :destroy]

    create :create do
      accept [:name]
    end

    create :open do
      accept []
      change set_attribute(:name, "opened")
    end
  end

  attributes do
    uuid_primary_key :id
    attribute :name, :string
  end
end
