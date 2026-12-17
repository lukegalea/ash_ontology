# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Preparations.Types do
  @moduledoc "Supplies `AshOntology.Type`'s rows to the simple data layer."

  use Ash.Resource.Preparation

  alias Ash.DataLayer.Simple
  alias AshOntology.Type

  @impl true
  def prepare(query, _opts, _context) do
    Simple.set_data(query, Type.rows())
  end
end
