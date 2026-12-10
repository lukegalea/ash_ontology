# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Test.Union.Visits do
  @moduledoc "The test union: one canonical relation over one legacy branch and an owned one."
  use AshStrangler.Union

  union do
    schema("test_union")
    view("visits")

    column(:name, :string)

    legacy :main do
      twin(AshOntology.Test.Legacy.ItemsTwin)
      phase :read_from_legacy
      refused_because("the legacy system still writes these rows")
      key(:id, strategy: {:uuid_v5, namespace: "6b1e0c1e-7a54-5d8e-9b1a-3f6f1c9d2a10"})
      map(:name, from: :name)
    end

    owned(:native)
  end
end
