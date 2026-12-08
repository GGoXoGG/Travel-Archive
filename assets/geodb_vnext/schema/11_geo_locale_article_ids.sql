-- Page IDs refer to articles in the language of this locale pack.
CREATE TABLE country_wikipedia_pages (
  country_id INTEGER NOT NULL PRIMARY KEY,
  page_id INTEGER NOT NULL CHECK(page_id > 0)
) WITHOUT ROWID;

CREATE TABLE destination_wikipedia_pages (
  destination_id INTEGER NOT NULL PRIMARY KEY,
  page_id INTEGER NOT NULL CHECK(page_id > 0)
) WITHOUT ROWID;
