local HOME = os.getenv("HOME")
local WHISPER_DIR = HOME .. "/Documents/projects/local-whisper-dictation/whisper.cpp"
local WHISPER_BIN = WHISPER_DIR .. "/build/bin/whisper-stream"
local WHISPER_MODEL = WHISPER_DIR .. "/models/ggml-large-v3.bin"
local TRANSCRIPT_FILE = "/tmp/whisper_stream_session.txt"

local dictation = {
  task = nil,
  running = false,
  stopRequested = false,
}

local function notify(msg)
  hs.notify.new({
    title = "Local Dictation",
    informativeText = msg,
  }):send()
end

local function fileExists(path)
  local f = io.open(path, "r")
  if f then
    f:close()
    return true
  end
  return false
end

local function appendToTranscript(chunk)
  if not chunk or chunk == "" then
    return
  end

  local f = io.open(TRANSCRIPT_FILE, "a")
  if not f then
    return
  end
  f:write(chunk)
  f:close()
end

local function readFile(path)
  local f = io.open(path, "r")
  if not f then
    return nil
  end
  local content = f:read("*a")
  f:close()
  return content
end

local function trim(s)
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function extractLastFinalUtterance(content)
  if not content or content == "" then
    return nil
  end

  local lastBlock = nil
  for block in content:gmatch("### Transcription.-START.-\n(.-)\n### Transcription.-END") do
    lastBlock = block
  end

  if not lastBlock then
    return nil
  end

  local pieces = {}
  for line in lastBlock:gmatch("[^\r\n]+") do
    local clean = line:gsub("\27%[[0-9;]*[A-Za-z]", "")
    local text = clean:match("^%[[^%]]+%]%s*(.+)$")
    if text then
      text = trim(text)
      if text ~= "" then
        table.insert(pieces, text)
      end
    end
  end

  local utterance = trim(table.concat(pieces, " "):gsub("%s+", " "))
  if utterance == "" then
    return nil
  end

  return utterance
end

local function finalizeAndInsert()
  local content = readFile(TRANSCRIPT_FILE)
  local utterance = extractLastFinalUtterance(content)

  if not utterance then
    notify("No finalized utterance found")
    return
  end

  if hs.eventtap.isSecureInputEnabled() then
    notify("Secure Input enabled: cannot type into focused app")
    return
  end

  hs.eventtap.keyStrokes(utterance .. " ")
end

local function onTaskExit(exitCode)
  local shouldInsert = dictation.stopRequested

  dictation.running = false
  dictation.stopRequested = false
  dictation.task = nil

  if shouldInsert then
    finalizeAndInsert()
  elseif exitCode ~= 0 then
    notify("whisper-stream exited unexpectedly (" .. tostring(exitCode) .. ")")
  end
end

local function startDictation()
  if dictation.running then
    return
  end

  if not fileExists(WHISPER_BIN) then
    notify("Missing binary: " .. WHISPER_BIN)
    return
  end

  if not fileExists(WHISPER_MODEL) then
    notify("Missing model: " .. WHISPER_MODEL)
    return
  end

  local reset = io.open(TRANSCRIPT_FILE, "w")
  if reset then
    reset:write("")
    reset:close()
  end

  local args = {
    "-m", WHISPER_MODEL,
    "-l", "en",
    "--step", "0",
    "--length", "5000",
    "-vth", "0.6",
    "-t", "6",
  }

  dictation.task = hs.task.new(
    WHISPER_BIN,
    function(exitCode, stdOut, stdErr)
      appendToTranscript(stdOut)
      appendToTranscript(stdErr)
      onTaskExit(exitCode)
    end,
    function(_, stdOut, stdErr)
      appendToTranscript(stdOut)
      appendToTranscript(stdErr)
      return true
    end,
    args
  )

  if not dictation.task then
    notify("Failed to create whisper-stream task")
    return
  end

  dictation.task:setWorkingDirectory(WHISPER_DIR)

  if not dictation.task:start() then
    dictation.task = nil
    notify("Failed to start whisper-stream")
    return
  end

  dictation.running = true
  dictation.stopRequested = false
  notify("Dictation started")
end

local function stopDictation()
  if not dictation.running or not dictation.task then
    return
  end

  dictation.stopRequested = true
  dictation.task:interrupt()
  notify("Dictation stopping")
end

hs.hotkey.bind({}, "f18", function()
  if dictation.running then
    stopDictation()
  else
    startDictation()
  end
end)

notify("Loaded: double right-command toggles dictation")
