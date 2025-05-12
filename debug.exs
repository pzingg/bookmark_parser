content = File.read!("test/examples/simple.html")

IO.puts("Parsing content:")
IO.puts(content)
IO.puts("\n")

case Floki.parse_document(content) do
  {:ok, document} ->
    IO.puts("Document parsed successfully")

    dl_elements = Floki.find(document, "dl")
    IO.puts("DL elements found: #{length(dl_elements)}")

    if length(dl_elements) > 0 do
      dl = List.first(dl_elements)
      IO.inspect(dl, label: "First DL element")

      dt_elements = Floki.find(dl, "dt")
      IO.puts("DT elements found: #{length(dt_elements)}")

      if length(dt_elements) > 0 do
        dt = List.first(dt_elements)
        IO.inspect(dt, label: "First DT element")

        a_elements = Floki.find(dt, "a")
        IO.puts("A elements found: #{length(a_elements)}")

        if length(a_elements) > 0 do
          a = List.first(a_elements)
          IO.inspect(a, label: "First A element")
        end
      end
    end

  error ->
    IO.puts("Error parsing document: #{inspect(error)}")
end

# Also test our parser directly
alias BookmarkParser.Parser

IO.puts("\nTesting our parser:")
case Parser.parse(content) do
  {:ok, root} ->
    IO.inspect(root, label: "Parsed root")
    IO.puts("Children count: #{length(root.children)}")

    flat = BookmarkParser.flatten(root)
    IO.puts("Flattened entries: #{length(flat)}")

  error ->
    IO.puts("Error with our parser: #{inspect(error)}")
end
