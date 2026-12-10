# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Test.Facade.WorkItem do
  @moduledoc """
  A facade with no storage of its own, over the test strangled resource — so
  the generator's facade hop chain walks down through the strangled hop.
  """

  use Ash.Resource,
    domain: AshOntology.Test.Domain,
    data_layer: Ash.DataLayer.Simple,
    extensions: [AshStrangler.Facade]

  attributes do
    attribute :id, :uuid, primary_key?: true, allow_nil?: false, public?: true
    attribute :login, :string, public?: true
  end

  facade do
    source AshOntology.Test.Strangler.User

    map(:id, from: :id)
    map(:login, from: :email)
  end
end
