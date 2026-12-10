# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Test.Legacy.UserTwin do
  @moduledoc """
  The legacy relation behind the test strangled resource: a snapshot twin as
  `ash_strangler` declares it — private, read-only, `migrate? false`.
  """

  use Ash.Resource,
    domain: AshOntology.Test.Domain,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshStrangler.Twin]

  postgres do
    table "users"
    schema("legacy")
    repo(AshOntology.Test.Repo)
    migrate?(false)
  end

  attributes do
    attribute :id, :integer, primary_key?: true, allow_nil?: false
    attribute :email, :string
    attribute :notes, :string
  end
end
