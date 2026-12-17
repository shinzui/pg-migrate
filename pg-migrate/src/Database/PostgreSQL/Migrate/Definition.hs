{-# LANGUAGE PatternSynonyms #-}

module Database.PostgreSQL.Migrate.Definition
  ( IdentifierError (..),
    PostgresIdentifierError (..),
    DefinitionError
      ( InvalidComponentName,
        InvalidMigrationName,
        InvalidSql,
        InvalidEmbeddedMigrationFile,
        InvalidLedgerSchema,
        input,
        reason,
        file,
        postgresIdentifierReason
      ),
    componentName,
    migrationName,
    migrationId,
    migrationFingerprint,
    sqlMigration,
    transactionMigration,
    sessionMigration,
    migrationComponent,
    migrationComponentFromEmbeddedSql,
  )
where

import Crypto.Hash qualified as Hash
import Data.ByteArray qualified as ByteArray
import Data.ByteString qualified as ByteString
import Data.Char qualified as Char
import Data.Set qualified as Set
import Data.Text qualified as Text
import Data.Text.Encoding qualified as Text.Encoding
import Database.PostgreSQL.Migrate.Sql
  ( SqlError,
    sqlScanTransactionMode,
    validateSql,
  )
import Database.PostgreSQL.Migrate.Types
import Hasql.Session qualified as Hasql.Session
import Hasql.Transaction qualified as Hasql.Transaction
import PgMigrate.Prelude

-- | Reason a component or migration identifier was rejected.
data IdentifierError
  = EmptyIdentifier
  | IdentifierHasSurroundingWhitespace
  | IdentifierContainsSlash
  | IdentifierTooLong
      { actualBytes :: !Int,
        maximumBytes :: !Int
      }
  | IdentifierContainsNonPrintableAscii !Char
  deriving stock (Generic, Eq, Show)

-- | Reason a PostgreSQL schema identifier was rejected.
data PostgresIdentifierError
  = EmptyPostgresIdentifier
  | PostgresIdentifierContainsNul
  | PostgresIdentifierHasReservedPrefix
  | PostgresIdentifierTooLong
      { actualBytes :: !Int,
        maximumBytes :: !Int
      }
  deriving stock (Generic, Eq, Show)

-- | Structured failure from a public smart constructor.
data DefinitionError
  = InvalidComponentName
      { input :: !Text,
        reason :: !IdentifierError
      }
  | InvalidMigrationName
      { input :: !Text,
        reason :: !IdentifierError
      }
  | SqlDefinitionError !(Maybe (Text, Text)) !SqlError
  | InvalidEmbeddedMigrationFile
      { file :: !FilePath
      }
  | InvalidLedgerSchema
      { input :: !Text,
        postgresIdentifierReason :: !PostgresIdentifierError
      }
  deriving stock (Generic)

-- | A SQL validation failure. Matching exposes its cause, and constructing one
-- directly gives it no embedded migration location.
pattern InvalidSql :: SqlError -> DefinitionError
pattern InvalidSql cause <- SqlDefinitionError _ cause
  where
    InvalidSql cause = SqlDefinitionError Nothing cause

{-# COMPLETE InvalidComponentName, InvalidMigrationName, InvalidSql, InvalidEmbeddedMigrationFile, InvalidLedgerSchema #-}

instance Eq DefinitionError where
  InvalidComponentName name why == InvalidComponentName otherName otherWhy =
    name == otherName && why == otherWhy
  InvalidMigrationName name why == InvalidMigrationName otherName otherWhy =
    name == otherName && why == otherWhy
  InvalidSql cause == InvalidSql otherCause = cause == otherCause
  InvalidEmbeddedMigrationFile path == InvalidEmbeddedMigrationFile otherPath = path == otherPath
  InvalidLedgerSchema name why == InvalidLedgerSchema otherName otherWhy =
    name == otherName && why == otherWhy
  _ == _ = False

instance Show DefinitionError where
  showsPrec precedence definitionError =
    showParen (precedence > 10) $ case definitionError of
      InvalidComponentName name why ->
        showString "InvalidComponentName {input = "
          . shows name
          . showString ", reason = "
          . shows why
          . showChar '}'
      InvalidMigrationName name why ->
        showString "InvalidMigrationName {input = "
          . shows name
          . showString ", reason = "
          . shows why
          . showChar '}'
      SqlDefinitionError location cause ->
        showLocation location . showString "InvalidSql " . showsPrec 11 cause
      InvalidEmbeddedMigrationFile path ->
        showString "InvalidEmbeddedMigrationFile {file = " . shows path . showChar '}'
      InvalidLedgerSchema name why ->
        showString "InvalidLedgerSchema {input = "
          . shows name
          . showString ", postgresIdentifierReason = "
          . shows why
          . showChar '}'
    where
      showLocation Nothing = id
      showLocation (Just (component, migration)) =
        showString (Text.unpack component)
          . showChar '/'
          . showString (Text.unpack migration)
          . showString ": "

-- | Validate a component identifier.
componentName :: Text -> Either DefinitionError ComponentName
componentName input =
  ComponentName <$> first (InvalidComponentName input) (validateIdentifier input)

-- | Validate a migration identifier.
migrationName :: Text -> Either DefinitionError MigrationName
migrationName input =
  MigrationName <$> first (InvalidMigrationName input) (validateIdentifier input)

-- | Validate and combine component and migration identifiers.
migrationId :: Text -> Text -> Either DefinitionError MigrationId
migrationId componentInput migrationInput =
  MigrationId
    <$> componentName componentInput
    <*> migrationName migrationInput

-- | Compute the canonical SHA-256 fingerprint of exact payload bytes.
migrationFingerprint :: ByteString -> MigrationChecksum
migrationFingerprint bytes =
  MigrationChecksum
    (ByteArray.convert (Hash.hashWith Hash.SHA256 bytes))

-- | Validate SQL and derive its transaction mode and exact-byte checksum.
sqlMigration :: Text -> ByteString -> Either DefinitionError Migration
sqlMigration nameInput sqlBytes = do
  name <- migrationName nameInput
  sqlScan <- first InvalidSql (validateSql sqlBytes)
  pure
    Migration
      { name,
        description = Nothing,
        mode = sqlScanTransactionMode sqlScan,
        kind = SqlKind,
        checksum = migrationFingerprint sqlBytes,
        action = SqlAction sqlBytes
      }

-- | Define a transactional Haskell migration with an explicit fingerprint.
transactionMigration ::
  Text ->
  MigrationChecksum ->
  Hasql.Transaction.Transaction () ->
  Either DefinitionError Migration
transactionMigration nameInput checksum action = do
  name <- migrationName nameInput
  pure
    Migration
      { name,
        description = Nothing,
        mode = Transactional,
        kind = HaskellKind,
        checksum,
        action = TransactionAction action
      }

-- | Define a nontransactional session migration with an explicit fingerprint.
sessionMigration ::
  Text ->
  MigrationChecksum ->
  Hasql.Session.Session () ->
  Either DefinitionError Migration
sessionMigration nameInput checksum action = do
  name <- migrationName nameInput
  pure
    Migration
      { name,
        description = Nothing,
        mode = NonTransactional,
        kind = HaskellKind,
        checksum,
        action = SessionAction action
      }

-- | Define a component with validated dependency names and ordered migrations.
migrationComponent ::
  Text ->
  Set Text ->
  NonEmpty Migration ->
  Either DefinitionError MigrationComponent
migrationComponent nameInput dependencyInputs migrations = do
  name <- componentName nameInput
  dependencies <-
    Set.fromList <$> traverse componentName (Set.toAscList dependencyInputs)
  pure MigrationComponent {name, dependencies, migrations}

-- | Define a component from ordered @.sql@ names and exact embedded bytes.
migrationComponentFromEmbeddedSql ::
  Text ->
  Set Text ->
  NonEmpty (FilePath, ByteString) ->
  Either DefinitionError MigrationComponent
migrationComponentFromEmbeddedSql nameInput dependencyInputs entries = do
  migrations <- traverse migrationFromEntry entries
  migrationComponent nameInput dependencyInputs migrations
  where
    migrationFromEntry (file, sqlBytes) = do
      localName <-
        maybe
          (Left (InvalidEmbeddedMigrationFile file))
          Right
          (Text.stripSuffix ".sql" (Text.pack file))
      first (locateSqlError localName) (sqlMigration localName sqlBytes)
    locateSqlError localName (InvalidSql cause) =
      SqlDefinitionError (Just (nameInput, localName)) cause
    locateSqlError _ otherError = otherError

validateIdentifier :: Text -> Either IdentifierError Text
validateIdentifier value
  | Text.null value = Left EmptyIdentifier
  | Text.strip value /= value = Left IdentifierHasSurroundingWhitespace
  | Text.any (== '/') value = Left IdentifierContainsSlash
  | byteLength > maximumIdentifierBytes =
      Left
        IdentifierTooLong
          { actualBytes = byteLength,
            maximumBytes = maximumIdentifierBytes
          }
  | Just invalidCharacter <- Text.find (not . isPrintableAscii) value =
      Left (IdentifierContainsNonPrintableAscii invalidCharacter)
  | otherwise = Right value
  where
    byteLength = ByteString.length (Text.Encoding.encodeUtf8 value)

maximumIdentifierBytes :: Int
maximumIdentifierBytes = 200

isPrintableAscii :: Char -> Bool
isPrintableAscii character =
  let codePoint = Char.ord character
   in codePoint >= 0x20 && codePoint <= 0x7E
