defmodule BookmarkParserTest do
  use ExUnit.Case

  alias BookmarkParser.BookmarkFolder
  alias BookmarkParser.BookmarkEntry
  doctest BookmarkParser

  @test_file "test/examples/bookmarks1.html"

  describe "parse_file/1" do
    test "parses a valid bookmark file" do
      assert {:ok, result} = BookmarkParser.parse_file(@test_file)
      assert is_struct(result)
      assert Map.has_key?(result, :children)
    end

    test "returns error for non-existent file" do
      assert {:error, _reason} = BookmarkParser.parse_file("nonexistent.html")
    end
  end

  describe "parse_string/1" do
    test "parses valid bookmark content" do
      content = """
      <!DOCTYPE NETSCAPE-Bookmark-file-1>
      <META HTTP-EQUIV="Content-Type" CONTENT="text/html; charset=UTF-8">
      <TITLE>Bookmarks</TITLE>
      <H1>Bookmarks</H1>
      <DL><p>
          <DT><H3 ADD_DATE="1622548800" LAST_MODIFIED="1622548800">Example Folder</H3>
          <DL><p>
              <DT><A HREF="https://example.com/" ADD_DATE="1622548800">Example Website</A>
          </DL><p>
      </DL><p>
      """

      assert {:ok, result} = BookmarkParser.parse_string(content)
      assert is_struct(result)
      assert Map.has_key?(result, :title)
    end

    test "returns error for invalid content" do
      assert {:error, _reason} = BookmarkParser.parse_string("invalid content")
    end
  end

  describe "flatten/1" do
    test "flattens a bookmark structure to a list of entries" do
      # Create a test bookmark structure
      folder = %BookmarkFolder{
        title: "Test Folder",
        children: [
          %BookmarkEntry{
            href: "https://example.com",
            title: "Example"
          },
          %BookmarkFolder{
            title: "Subfolder",
            children: [
              %BookmarkEntry{
                href: "https://sub.example.com",
                title: "Sub Example"
              }
            ]
          }
        ]
      }

      flattened = BookmarkParser.flatten(folder)

      assert length(flattened) == 2
      assert Enum.all?(flattened, fn entry -> Map.has_key?(entry, :href) end)
      assert Enum.any?(flattened, fn %{href: href} -> href == "https://example.com" end)
      assert Enum.any?(flattened, fn %{href: href} -> href == "https://sub.example.com" end)
    end
  end

  describe "count_entries/1" do
    test "counts the total number of bookmark entries" do
      {:ok, bookmarks} = BookmarkParser.parse_file(@test_file)
      count = BookmarkParser.count_entries(bookmarks)
      assert is_integer(count) and count > 0
    end
  end

  describe "filter_bookmarks/2" do
    test "filters bookmarks based on predicate" do
      {:ok, bookmarks} = BookmarkParser.parse_file(@test_file)

      # Filter for bookmarks containing "example" in title
      filtered =
        BookmarkParser.filter_bookmarks(bookmarks, fn entry ->
          String.contains?(String.downcase(entry.title), "example")
        end)

      # Make assertions based on your test file
      assert is_list(filtered)
    end
  end
end
