# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Test.Repo do
  @moduledoc """
  A repo the test twins name in their `postgres` blocks. It is never started:
  every relation in the tests is read from declarations, and no test touches
  the database.
  """

  use Ecto.Repo, otp_app: :ash_ontology, adapter: Ecto.Adapters.Postgres
end
