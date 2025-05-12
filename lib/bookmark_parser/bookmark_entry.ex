defmodule BookmarkParser.BookmarkEntry do
  @moduledoc """
  Represents a single bookmark entry containing a URL.
  """

  @type t :: %__MODULE__{
          href: String.t(),
          title: String.t(),
          add_date: String.t() | nil,
          last_modified: String.t() | nil,
          icon: String.t() | nil,
          tags: String.t() | nil
        }

  defstruct [
    :href,
    :title,
    :add_date,
    :last_modified,
    :icon,
    :tags
  ]
end
