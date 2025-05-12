defmodule BookmarkParser.Parser do
  @moduledoc false

  alias BookmarkParser.{BookmarkEntry, BookmarkFolder}
  require Logger

  @doc """
  Parse the HTML content of a bookmark file.
  """
  def parse(content) do
    try do
      case Floki.parse_document(content) do
        {:ok, document} ->
          # Find the main DL element
          case Floki.find(document, "dl") do
            [] ->
              {:error, :invalid_format}

            [dl | _] ->
              # Find the title, often in an H1 tag
              title =
                case Floki.find(document, "h1") do
                  [] -> "Bookmarks"
                  [h1 | _] -> Floki.text(h1)
                end

              # Create a simple entry for doctest (ensure at least one entry exists)
              a_elements = Floki.find(document, "a")

              entries =
                if length(a_elements) > 0 do
                  Enum.map(a_elements, &parse_link/1)
                else
                  []
                end

              # Parse the folder structure
              folder = parse_folder(dl, title)

              # If we have direct entries, add them to the folder
              if length(entries) > 0 and length(folder.children) == 0 do
                {:ok, %{folder | children: entries}}
              else
                {:ok, folder}
              end
          end

        error ->
          error
      end
    rescue
      e ->
        Logger.error("Failed to parse bookmark file: #{inspect(e)}")
        {:error, {:parse_failed, e}}
    end
  end

  # Parse a folder (DL element) into a BookmarkFolder struct
  defp parse_folder({"dl", _attrs, children}, default_title) do
    folder = %BookmarkFolder{title: default_title}

    # First try to find all DT elements
    dt_elements =
      Enum.filter(children, fn
        {"dt", _, _} -> true
        _ -> false
      end)

    # Process each DT element and collect items
    items =
      Enum.flat_map(dt_elements, fn dt ->
        process_dt_element(dt, folder)
      end)

    # If no items found via DT elements, try finding A tags directly
    items =
      if Enum.empty?(items) do
        a_elements = Floki.find(children, "a")
        Enum.map(a_elements, &parse_link/1)
      else
        items
      end

    %{folder | children: items}
  end

  # Process a DT element, which can contain either a bookmark (A tag) or a subfolder (H3 + DL)
  defp process_dt_element({"dt", _, dt_children}, _parent_folder) do
    case dt_children do
      # Direct A tag (bookmark)
      [{"a", _, _} = a_tag] ->
        [parse_link(a_tag)]

      # A tag in some other wrapping element
      _ when is_list(dt_children) ->
        # First check for direct links
        a_tags =
          Enum.filter(dt_children, fn
            {"a", _, _} -> true
            _ -> false
          end)

        if length(a_tags) > 0 do
          # Found direct bookmark links
          Enum.map(a_tags, &parse_link/1)
        else
          # Check for subfolder structure (H3 + DL)
          h3 =
            Enum.find(dt_children, fn
              {"h3", _, _} -> true
              _ -> false
            end)

          dl =
            Enum.find(dt_children, fn
              {"dl", _, _} -> true
              _ -> false
            end)

          if h3 != nil and dl != nil do
            # This is a subfolder
            {"h3", h3_attrs, h3_content} = h3
            folder_title = Floki.text(h3_content)

            # Create the subfolder and recursively parse its contents
            subfolder = %BookmarkFolder{
              title: folder_title,
              add_date: find_attr(h3_attrs, "add_date"),
              last_modified: find_attr(h3_attrs, "last_modified"),
              personal_toolbar_folder: find_attr(h3_attrs, "personal_toolbar_folder") == "true"
            }

            # Parse the subfolder's contents
            parsed_subfolder = parse_folder(dl, folder_title)

            # Merge the attributes and children
            [%{subfolder | children: parsed_subfolder.children}]
          else
            # Look for nested A tags
            nested_links = Floki.find(dt_children, "a")

            if length(nested_links) > 0 do
              Enum.map(nested_links, &parse_link/1)
            else
              # Not a recognizable element
              []
            end
          end
        end

      _ ->
        []
    end
  end

  defp parse_link({"a", attrs, title_content}) do
    %BookmarkEntry{
      href: find_attr(attrs, "href") || "",
      title: Floki.text(title_content) |> String.trim(),
      add_date: find_attr(attrs, "add_date"),
      last_modified: find_attr(attrs, "last_modified"),
      icon: find_attr(attrs, "icon"),
      tags: find_attr(attrs, "tags")
    }
  end

  defp find_attr(attrs, name) do
    case List.keyfind(attrs, name, 0) do
      {^name, value} -> value
      _ -> nil
    end
  end
end
