defmodule BookmarkParser do
  @moduledoc """
  BookmarkParser is a library for parsing Netscape bookmark files.

  It can parse bookmark files exported from browsers like Chrome, Firefox, Safari, etc.
  The parser transforms the bookmarks into a tree structure of folders and entries.

  ## Examples

      iex> content = \"""
      ...> <!DOCTYPE NETSCAPE-Bookmark-file-1>
      ...> <META HTTP-EQUIV="Content-Type" CONTENT="text/html; charset=UTF-8">
      ...> <TITLE>Bookmarks</TITLE>
      ...> <H1>Bookmarks</H1>
      ...> <DL><p>
      ...>   <DT><A HREF="https://example.com/">Example</A>
      ...> </DL><p>
      ...> \"""
      iex> {:ok, bookmarks} = BookmarkParser.parse_string(content)
      iex> bookmarks.title
      "Bookmarks"
      iex> flat_list = BookmarkParser.flatten(bookmarks)
      iex> length(flat_list) > 0
      true
      iex> Enum.all?(flat_list, fn entry -> Map.has_key?(entry, :href) end)
      true
  """

  alias BookmarkParser.Parser

  @doc """
  Parses a bookmark file and returns a tree structure of folders and entries.

  ## Parameters
    - path: The file path to the bookmark file

  ## Returns
    - `{:ok, bookmark_folder}` on success with the parsed BookmarkFolder struct
    - `{:error, reason}` on failure with reason for the error
  """
  def parse_file(path) do
    case File.read(path) do
      {:ok, content} -> parse_string(content)
      error -> error
    end
  end

  @doc """
  Parses bookmark content from a string.

  ## Parameters
    - content: String containing the bookmark HTML content

  ## Returns
    - `{:ok, bookmark_folder}` on success with the parsed BookmarkFolder struct
    - `{:error, reason}` on failure with reason for the error
  """
  def parse_string(content) do
    Parser.parse(content)
  end

  @doc """
  Flattens a bookmark tree structure into a list of BookmarkEntry structs.

  ## Parameters
    - bookmark_tree: A BookmarkFolder or BookmarkEntry struct

  ## Returns
    - List of BookmarkEntry structs
  """
  def flatten(bookmark_tree) do
    cond do
      is_struct(bookmark_tree) && Map.has_key?(bookmark_tree, :children) ->
        # This is a folder
        Enum.flat_map(bookmark_tree.children, &flatten/1)

      is_struct(bookmark_tree) && Map.has_key?(bookmark_tree, :href) ->
        # This is an entry
        [bookmark_tree]

      is_list(bookmark_tree) ->
        Enum.flat_map(bookmark_tree, &flatten/1)

      true ->
        []
    end
  end

  @doc """
  Counts the total number of bookmark entries in the tree.

  ## Parameters
    - bookmark_tree: A BookmarkFolder or BookmarkEntry struct

  ## Returns
    - Integer count of bookmark entries
  """
  def count_entries(bookmark_tree) do
    bookmark_tree |> flatten() |> length()
  end

  @doc """
  Filters bookmarks by a given predicate function.

  ## Parameters
    - bookmark_tree: A BookmarkFolder or BookmarkEntry struct
    - predicate: Function that takes a BookmarkEntry and returns boolean

  ## Returns
    - List of BookmarkEntry structs that match the predicate
  """
  def filter_bookmarks(bookmark_tree, predicate) do
    bookmark_tree |> flatten() |> Enum.filter(predicate)
  end
end
