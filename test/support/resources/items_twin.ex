# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Test.Legacy.ItemsTwin do
  @moduledoc "The legacy relation behind the test union and derived declarations."
  use Ash.Resource,
    domain: nil,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshStrangler.Twin],
    # Read only as the relation behind the union and derived declarations: no domain lists it.
    validate_domain_inclusion?: false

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
