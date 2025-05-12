defmodule BookmarkParser.BookmarkFolder do
  @moduledoc """
  Represents a folder containing bookmarks or other folders.
  """

  alias BookmarkParser.{BookmarkEntry, BookmarkFolder}

  @type child :: BookmarkEntry.t() | BookmarkFolder.t()
  @type t :: %__MODULE__{
          title: String.t(),
          add_date: String.t() | nil,
          last_modified: String.t() | nil,
          personal_toolbar_folder: boolean(),
          children: [child()]
        }

  defstruct [
    :title,
    :add_date,
    :last_modified,
    personal_toolbar_folder: false,
    children: []
  ]

  @doc """
  Creates a new bookmark folder.

  ## Parameters
    - title: The name of the folder
    - opts: Additional options (add_date, last_modified, personal_toolbar_folder)
  """
  def new(title, opts \\ []) do
    %__MODULE__{
      title: title,
      add_date: Keyword.get(opts, :add_date),
      last_modified: Keyword.get(opts, :last_modified),
      personal_toolbar_folder: Keyword.get(opts, :personal_toolbar_folder, false),
      children: []
    }
  end
end
