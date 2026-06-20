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
        Floki.traverse_and_update(document, fn
          {tag, _attrs, children} = node ->
            if tag not in ["title", "dt", "dl", "h1", "h3", "a"] do
              # Removes "meta", "p", and "hr" to simplify processing
              children
            else
              node
            end

          other ->
            other
        end)
        |> parse_document()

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
        process_bookmark_content(dl, title)
    end
  end

  defp find_title(document) do
    case Floki.find(document, "h1") do
      [] -> "Bookmarks"
      [h1 | _] -> Floki.text(h1)
    end
  end

  defp process_bookmark_content(dl, title) do
    # Parse the folder structure
    {:ok, parse_folder(dl, title)}
  end

  # Parse a folder (DL element) into a BookmarkFolder struct
  defp parse_folder({"dl", _attrs, children}, title) do
    folder = %BookmarkFolder{title: title}

    # First try to find all DT elements
    items =
      Enum.reduce(children, [], fn
        # Process each DT element and collect items
        {"dt", _, _} = dt, acc ->
          dt_items = process_dt_element(dt, title) |> List.flatten()
          [dt_items | acc]

        {tag, attrs, children}, acc ->
          IO.puts(
            "parse folder #{title} unexpected DL child {#{tag}, #{inspect(attrs)}, #{inspect(children)}}"
          )

          acc
      end)
      |> List.flatten()
      |> Enum.reverse()

    %{folder | children: items}
  end

  # Process a DT element, which can contain either a bookmark (A tag) or a subfolder (H3 + DL)
  defp process_dt_element({"dt", _, dt_children}, title) do
    process_dt_children(dt_children, title)
  end

  defp process_dt_children(dt_children, title) do
    Enum.reduce(dt_children, {[], nil}, fn
      {"h3", _, _} = h3, {acc, _} ->
        # Accumulate for subfolder structure (H3 + DL)
        {acc, h3}

      {"dl", _, _} = dl, {acc, h3} when not is_nil(h3) ->
        {[create_subfolder(h3, dl) | acc], nil}

      {"a", _, _} = a, {acc, _} ->
        {[parse_link(a) | acc], nil}

      {"dt", _, _} = dt, {acc, _} ->
        dt_items = process_dt_element(dt, title) |> List.flatten()
        {[dt_items | acc], nil}

      _, acc ->
        acc
    end)
    |> elem(0)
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
