This repository is responsible for parsing netscape bookmark files from the bookmark export function.

It should define 2 structs, BookmarkEntry and BookmarkFolder.

it can parse a file or a string, into a nested tree of bookmark entries and bookmark folders.

it should expose helper functions to extract results from these, one of which can flatten them to a list of bookmark entries only.

it should contain tests to ensure it can read the format correctly.

