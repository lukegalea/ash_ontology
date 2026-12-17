# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Test.Strangler.User do
  @moduledoc """
  The test strangled resource: a view over the legacy relation the twin
  declares, at `:read_from_legacy`.
  """

  use Ash.Resource,
    domain: AshOntology.Test.Domain,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshStrangler.Resource]

  postgres do
    table "users"
    schema("strangler")
    repo(AshOntology.Test.Repo)
    migrate?(false)
  end

  attributes do
    attribute :id, :uuid, primary_key?: true, allow_nil?: false, writable?: false, public?: true
    attribute :email, :string, public?: true
  end

  strangler do
    phase :read_from_legacy

    source AshOntology.Test.Legacy.UserTwin do
      key(:id, from: :id, strategy: {:uuid_v5, namespace: "6b1e8b2c-6f6d-4a4a-9f1a-5b0e0d3c4a71"})

      map(:email, from: :email)

      unmapped([:notes], because: "the notes are not part of this vocabulary")
    end
  end

  actions do
    defaults [:read, :create, :update, :destroy]
  end
end
