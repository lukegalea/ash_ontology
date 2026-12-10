# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Test.Keys do
  @moduledoc "The key kinds the test derived view's keys derive from."
  use AshStrangler.KeyKinds

  key_kinds do
    estate(0x0C12)
    logical(:derived_row, 0x010)
  end
end
