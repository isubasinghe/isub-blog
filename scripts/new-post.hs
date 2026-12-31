import Control.Exception (bracket)
import Control.Monad (forM_, when)
import Data.Char (isAlphaNum, isControl, toLower)
import Data.List (intercalate)
import Data.Time (defaultTimeLocale, formatTime, getZonedTime)
import System.Directory (doesFileExist)
import System.Environment (getArgs)
import System.Exit (die)
import System.FilePath ((</>), (<.>))
import System.IO (hClose, hPutStr)
import System.Posix.IO (OpenFileFlags (creat, exclusive), OpenMode (WriteOnly),
                        defaultFileFlags, fdToHandle, openFd)

slugify :: String -> String
slugify = intercalate "-" . words . map (\c -> if isAlphaNum c then toLower c else ' ')

-- YAML single-quoted strings escape an apostrophe by doubling it.
quote :: String -> String
quote s = "'" ++ concatMap (\c -> if c == '\'' then "''" else [c]) s ++ "'"

main :: IO ()
main = do
    args <- getArgs
    (title, description) <- case args of
        [t] -> pure (t, "")
        [t, d] -> pure (t, d)
        _ -> die "Usage: new-post TITLE [DESCRIPTION]"

    let slug = slugify title
        base = "src/content/blog" </> slug
        file = base <.> "md"
    when (null slug) $ die "The title needs at least one letter or number."
    when (any isControl (title ++ description)) $ die "Use single-line text without control characters."
    forM_ [file, base <.> "mdx"] $ \path -> do
        exists <- doesFileExist path
        when exists $ die ("Post already exists: " ++ path)

    today <- formatTime defaultTimeLocale "%Y-%-m-%-d" <$> getZonedTime
    let post = unlines
            [ "---"
            , "title: " ++ quote title
            , "path: " ++ quote slug
            , "description: " ++ quote description
            , "date: " ++ quote today
            , "---"
            , ""
            , "## " ++ title
            , ""
            ]
        flags = defaultFileFlags { creat = Just 0o666, exclusive = True }
    bracket (openFd file WriteOnly flags >>= fdToHandle) hClose (\h -> hPutStr h post)
    putStrLn file
