# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Test.Host.Projection do
  @moduledoc "A resource whose backing the test source declares as a host kind."
  use Ash.Resource,
    domain: AshOntology.Test.Domain,
    data_layer: Ash.DataLayer.Ets

  ets do
    private? true
  end

  actions do
    defaults [:read]
  end

  attributes do
    uuid_primary_key :id
  end

  relationships do
    belongs_to :fold, AshOntology.Test.Host.Fold, public?: true
  end
end

defmodule AshOntology.Test.Host.Fold do
  @moduledoc "A resource whose backing the test source declares as a folded host kind."
  use Ash.Resource,
    domain: AshOntology.Test.Domain,
    data_layer: Ash.DataLayer.Ets

  ets do
    private? true
  end

  actions do
    defaults [:read]
  end

  attributes do
    uuid_primary_key :id
    attribute :email, :string
    attribute :name, :string
  end
end
