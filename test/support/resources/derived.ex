# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Test.Derived.View do
  @moduledoc "The test derived view over the items twin."
  use AshStrangler.Derived

  derived do
    schema("test_derived")
    view("derived_view")
    twin(AshOntology.Test.Legacy.ItemsTwin)
    registry(AshOntology.Test.Keys)
    kind :derived_row
    from [:id]

    column(:item, :integer, null?: false)
    column(:label, :string)

    slot :named do
      filter expr(not is_nil(name))
      map(:item, from: :id)
      map(:label, from: :name)
    end
  end
end
