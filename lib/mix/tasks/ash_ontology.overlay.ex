# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule Mix.Tasks.AshOntology.Overlay do
  @shortdoc "Generate docs/ontology.json from the source's declarations and semantic manifest"

  @moduledoc """
  Writes the ontology overlay to the configured target (`docs/ontology.json`
  by default).

      mix ash_ontology.overlay           # rewrite the file
      mix ash_ontology.overlay --check   # fail if the file is out of date

  The overlay is built from the `AshOntology.Source` the host configures
  (`config :ash_ontology, source: MyApp.OntologySource`): its inventoried
  resources, its semantic manifest, its host-declared backing kinds and its
  recipe packs. `--source Module` and `--target PATH` override the config for
  one run.

  The file is a committed, generated file because the manifest is a dev and
  test concern: the file, not the generator, is what a release carries.
  `--check` fails when the committed file is not what the declarations render
  now.

  It never writes a host, port or database: a hop carries its declared
  `relation` (`%{repo, schema, table}`), not the package's deployment-scoped
  `dataset`.
  """

  use Mix.Task

  alias AshOntology.{Document, Generator}

  @requirements ["app.config"]

  @default_target "docs/ontology.json"

  @impl Mix.Task
  def run(argv) do
    {opts, _rest} =
      OptionParser.parse!(argv, strict: [check: :boolean, source: :string, target: :string])

    Mix.Task.run("compile")

    source = source(opts[:source])
    target = opts[:target] || Application.get_env(:ash_ontology, :target, @default_target)
    content = Document.encode(Generator.build(source))

    cond do
      opts[:check] ->
        check(target, content)

      File.exists?(target) and File.read!(target) == content ->
        Mix.shell().info("#{target} is current.")

      true ->
        File.write!(target, content)
        Mix.shell().info("Wrote #{target}.")
    end
  end

  @doc "The file's content for `source` (default: the configured one)."
  @spec render(module()) :: String.t()
  def render(source), do: Document.encode(Generator.build(source))

  @doc "The committed file's path, relative to the project root."
  @spec path() :: String.t()
  def path, do: Application.get_env(:ash_ontology, :target, @default_target)

  @doc """
  The `--check` verdict for `path` holding `content`: `:ok` when it is current,
  otherwise the failure the task reports and exit.
  """
  @spec check(Path.t(), String.t()) :: :ok
  def check(path, content) do
    committed = if File.exists?(path), do: File.read!(path)

    if committed == content do
      Mix.shell().info("#{path} is current.")
    else
      Mix.shell().error("""

      #{path} is out of date with the declarations it is generated from.

      #{Document.drift_report(committed, content)}
      Run `#{AshOntology.Generator.task()}` and commit the result.
      """)

      exit({:shutdown, 1})
    end
  end

  defp source(module) when is_binary(module) do
    source(List.wrap(String.split(module, ".")) |> Module.concat())
  end

  defp source(nil) do
    case Application.get_env(:ash_ontology, :source) do
      nil ->
        Mix.raise("set config :ash_ontology, source: <module implementing AshOntology.Source>")

      module ->
        source(module)
    end
  end

  defp source(module) when is_atom(module) do
    unless Code.ensure_loaded?(module) and function_exported?(module, :resources, 0) do
      Mix.raise("#{inspect(module)} does not implement the AshOntology.Source behaviour")
    end

    module
  end
end
