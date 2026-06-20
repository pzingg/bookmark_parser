defmodule BookmarkParser.Parser do
  @moduledoc false

  alias BookmarkParser.{BookmarkEntry, BookmarkFolder}
  require Logger

  @doc """
  Parse the HTML content of a bookmark file.
  """
  def parse(content) do
    case Floki.parse_document(content) do
      {:ok, document} ->
        document =
          Floki.traverse_and_update(document, fn
            {"p", _attrs, children} -> children
            other -> other
          end)

        parse_document(document)

      error ->
        error
    end
  rescue
    e ->
      Logger.error("Failed to parse bookmark file: #{inspect(e)}")
      {:error, {:parse_failed, e}}
  end

  defp parse_document(document) do
    # Find the main DL element
    case Floki.find(document, "dl") do
      [] ->
        {:error, :invalid_format}

      [dl | _] ->
        # Find the title, often in an H1 tag
        title = find_title(document)
        process_bookmark_content(dl, title, document)
    end
  end

  defp find_title(document) do
    case Floki.find(document, "h1") do
      [] -> "Bookmarks"
      [h1 | _] -> Floki.text(h1)
    end
  end

  defp process_bookmark_content(dl, title, document) do
    # Parse the folder structure
    {:ok, parse_folder(dl, title)}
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
    items = Enum.flat_map(dt_elements, &process_dt_element(&1, default_title))
    %{folder | children: items}
  end

  # Process a DT element, which can contain either a bookmark (A tag) or a subfolder (H3 + DL)
  defp process_dt_element({"dt", _, dt_children}, title) do
    process_dt_children(dt_children, title)
  end

  defp process_dt_children(dt_children, title) do
    # Check for subfolder structure (H3 + DL)
    {fldrs, as, dts, _} =
      Enum.reduce(dt_children, {[], [], [], nil}, fn
        {"h3", _, _} = h3, {fldrs, as, dts, _} ->
          {fldrs, as, dts, h3}

        {"dl", _, _} = dl, {fldrs, as, dts, h3} when not is_nil(h3) ->
          {[{h3, dl} | fldrs], as, dts, nil}

        {"a", _, _} = a, {fldrs, as, dts, h3} ->
          {fldrs, [a | as], dts, h3}

        {"dt", _, _} = dt, {fldrs, as, dts, h3} ->
          {fldrs, as, [dt | dts], h3}

        _, acc ->
          acc
      end)

    subfolders = Enum.map(fldrs, fn {h3, dl} -> create_subfolder(h3, dl) end)
    direct_links = Enum.map(as, &parse_link/1)
    grandchildren = Enum.flat_map(dts, &process_dt_element(&1, title))

    subfolders ++ direct_links ++ grandchildren
  end

  defp create_subfolder({"h3", h3_attrs, h3_content}, dl) do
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
    %{subfolder | children: parsed_subfolder.children}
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
