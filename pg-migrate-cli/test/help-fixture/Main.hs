module Main (main) where

import Database.PostgreSQL.Migrate.CLI
import Options.Applicative

main :: IO ()
main = do
  _ <-
    execParser
      ( info
          (migrationCommandParserWithoutPlan <**> helper)
          (fullDesc <> progDesc "Manage the fixture service migration plan")
      )
  pure ()
