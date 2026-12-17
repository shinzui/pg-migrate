---
okf_version: "0.2"
---

# Files

- [profile.dhall](profile.dhall)

# Improvement Request

- [Name new migrations from their description and survive an unfinished one](name-new-migrations-from-their-description-and-survive-an-unfinished-one.md) - `new` without `--name` creates a bare NNNN.sql, the comment-only file it writes then fails plan resolution as InvalidSql EmptySql without naming the file, and the parser's unused plan argument leads applications to resolve their plan before parsing, so even `--help` stops working until the SQL is written.
