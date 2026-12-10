# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Test.Legacy.ItemsTwin do
  @moduledoc "The legacy relation behind the test union and derived declarations."
  use Ash.Resource,
    domain: AshOntology.Test.Domain,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshStrangler.Twin]

  postgres do
    table "items"
    schema("legacy")
    repo(AshOntology.Test.Repo)
    migrate?(false)
  end

  attributes do
    attribute :id, :integer, primary_key?: true, allow_nil?: false
    attribute :name, :string
    attribute :booked_at, :naive_datetime
  end
end
