defmodule BookmarkParser.Helper do
  alias BookmarkParser.{BookmarkEntry, BookmarkFolder}
  @moduledoc false
  # Helper module to avoid circular dependencies

  @doc """
  Helper function to flatten bookmark structures
  """
  def flatten(%BookmarkFolder{children: children}) do
    Enum.flat_map(children, &flatten/1)
  end

  def flatten(%BookmarkEntry{} = entry) do
    [entry]
  end

  def flatten(entries) when is_list(entries) do
    Enum.flat_map(entries, &flatten/1)
  end

  def flatten(_), do: []
end
