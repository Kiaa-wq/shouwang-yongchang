"""Verify the menu flow on Windows with native keyboard and pointer input."""

import argparse
import ctypes as ct
from ctypes import wintypes as win
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time

from run_training_runtime import PROJECT


PROBE = r'''
local Probe={}
local D=Dora
local phase,status,points,last,nextFrame,pending,index=nil,nil,nil,nil,0,false,0
local elapsed=0
local lastMouseX,lastMouseY
local function report(name,node)
    local p=node:convertToWorldSpace(D.Vec2(node.width/2,node.height/2))
    local view=D.View.size
    print(string.format("YONGCHANG_POINT: %s %.6f %.6f",name,.5+p.x/view.width,.5-p.y/view.height))
end
function Probe.watch(name,read,positions)
    phase,status,points=name,read,positions
end
local node=D.Node();node:addTo(D.Director.entry)
node:schedule(function(dt)
    elapsed=elapsed+dt
    local mouse,visual=D.Mouse.position,D.App.visualSize
    if mouse.x~=lastMouseX or mouse.y~=lastMouseY then
        lastMouseX,lastMouseY=mouse.x,mouse.y
        print(string.format("YONGCHANG_MOUSE: %.6f %.6f",mouse.x/visual.width,mouse.y/visual.height))
    end
    if status then
        local value=phase.." "..status()
        if value~=last then
            last=value
            if points then for name,button in pairs(points) do report(name,button) end end
            print("YONGCHANG_MENU: "..value)
        end
    end
    if captureFolder and not pending and elapsed>=nextFrame then
        pending=true
        local target=string.format("%s/%05d-%07d.png",captureFolder,index,math.floor(elapsed*1000))
        D.Director:captureGameAsync(target,function(success)
            assert(success,"menu frame capture failed")
            pending=false;index=index+1
        end)
        nextFrame=elapsed+.11
    end
    return false
end)
return Probe
'''

WATCH = {
    "title": 'local label=function() return mode=="story" and "STORY_MENU" or mode=="new" and "NEW_SLOTS" or focus.current()==camp and "TRAINING" or focus.current()==endless and "ENDLESS" or "START" end\n'
             'watch("TITLE",label,{training=camp,start=story,newGame=newGame,first=slotButtons[1]})',
    "training": 'watch("TRAINING",function()\n'
                '    return hud.open() and hud.testFocus() or ("PLAY "..targetIndex.." "..p.w)\n'
                'end,{resume=hud.testResume,home=hud.testHome})',
    "story-reader": 'watch("STORY",function() return page.." "..line end,{reader=root})',
}

HUD_WATCH = '''    api.testResume,api.testHome=resumeButton,home
    api.testTravel=links[1] and links[1][2]
    resumeButton:slot("TapBegan",function() print("YONGCHANG_TAP: resume") end)
    home:slot("TapBegan",function() print("YONGCHANG_TAP: home") end)
    api.testFocus=function()
        local selected=focus.current()
        if selected==resumeButton then return "RESUME" end
        if selected==home then return "HOME" end
        for i,pair in ipairs(links) do if selected==pair[2] then return "TRAVEL "..i end end
        return "NONE"
    end
'''


def stage(path, recording):
    game = path / "Game"
    game.mkdir()
    folder = path / "frames"
    if recording:
        folder.mkdir()
    prefix = (f"local captureFolder={json.dumps(folder.as_posix(), ensure_ascii=False)}\n" if recording
              else "local captureFolder=nil\n")
    (game / "menu-probe.lua").write_text(prefix + PROBE, encoding="utf-8")
    for name, watcher in WATCH.items():
        text = (PROJECT / "Game" / f"{name}.lua").read_text(encoding="utf-8")
        test = '\nlocal watch=require("Game.menu-probe").watch\n' + watcher + "\n"
        # The title and reader now construct their nodes inside module functions.
        anchor = {"title": "title:schedule(layout)", "story-reader": "    return root", "training": "return hud"}.get(name)
        if anchor:
            assert text.count(anchor) == 1, f"Update the {name} probe location"
            text = text.replace(anchor, test + anchor)
        else:
            text += test
        (game / f"{name}.lua").write_text(text, encoding="utf-8")
    hud = (PROJECT / "Game" / "hud.lua").read_text(encoding="utf-8")
    assert hud.count("    return api\n") == 1
    (game / "hud.lua").write_text(hud.replace("    return api\n", HUD_WATCH + "    return api\n"), encoding="utf-8")
    slots = (PROJECT / "Game/save-slots.lua").read_text("utf-8")
    (game / "save-slots.lua").write_text(slots.replace("Dora.Content.writablePath", json.dumps(path.as_posix(), ensure_ascii=False)), "utf-8")
    original = json.dumps(PROJECT.as_posix(), ensure_ascii=False)
    init = ('local Content=require("Content")\n'
            f'Content:insertSearchPath(1,{original})\n'
            'Content:insertSearchPath(1,require("Path"):getScriptPath(...))\n')
    if recording:
        init += 'assert(Dora.Director:beginGameCapture(),"cannot start menu capture")\n'
    init += 'require("Game.title")\n'
    (path / "init.lua").write_text(init, encoding="utf-8")
    return folder


class NativeInput:
    def __init__(self, pid):
        self.user = u = ct.WinDLL("user32", use_last_error=True)
        self.hwnd = None
        callback_type = ct.WINFUNCTYPE(win.BOOL, win.HWND, win.LPARAM)
        u.EnumWindows.argtypes = (callback_type, win.LPARAM)
        u.GetWindowThreadProcessId.argtypes = (win.HWND, ct.POINTER(win.DWORD))
        u.IsWindowVisible.argtypes = (win.HWND,)
        u.SetForegroundWindow.argtypes = (win.HWND,)
        u.GetForegroundWindow.restype = win.HWND
        u.GetClientRect.argtypes = (win.HWND, ct.POINTER(win.RECT))
        u.ClientToScreen.argtypes = (win.HWND, ct.POINTER(win.POINT))
        u.MapVirtualKeyW.argtypes = (win.UINT, win.UINT)
        u.keybd_event.argtypes = (ct.c_ubyte, ct.c_ubyte, win.DWORD, ct.c_size_t)
        u.mouse_event.argtypes = (win.DWORD, win.DWORD, win.DWORD, win.DWORD, ct.c_size_t)

        @callback_type
        def choose(hwnd, _):
            owner = win.DWORD()
            u.GetWindowThreadProcessId(hwnd, ct.byref(owner))
            caption = ct.create_unicode_buffer(256)
            u.GetWindowTextW(hwnd, caption, len(caption))
            if owner.value == pid and u.IsWindowVisible(hwnd) and caption.value:
                self.hwnd = hwnd
                return False
            return True

        u.EnumWindows(choose, 0)
        if not self.hwnd:
            raise RuntimeError("The test Dora window was not found")
        u.SetWindowPos(self.hwnd, -1, 0, 0, 0, 0, 3)
        u.ShowWindow(self.hwnd, 9)
        u.SetForegroundWindow(self.hwnd)
        time.sleep(.3)
        foreground = u.GetForegroundWindow()
        foreground_thread = u.GetWindowThreadProcessId(foreground, None)
        own_thread = ct.windll.kernel32.GetCurrentThreadId()
        attached = foreground_thread and u.AttachThreadInput(own_thread, foreground_thread, True)
        try:
            u.SetForegroundWindow(self.hwnd)
        finally:
            if attached:
                u.AttachThreadInput(own_thread, foreground_thread, False)
        if u.GetForegroundWindow() != self.hwnd:
            bounds = win.RECT()
            u.GetWindowRect(self.hwnd, ct.byref(bounds))
            point = win.POINT((bounds.left+bounds.right)//2, bounds.top+13)
            u.WindowFromPoint.argtypes = (win.POINT,)
            u.WindowFromPoint.restype = win.HWND
            if u.GetAncestor(u.WindowFromPoint(point), 2) == self.hwnd:
                u.SetCursorPos(point.x, point.y)
                u.mouse_event(2, 0, 0, 0, 0)
                u.mouse_event(4, 0, 0, 0, 0)
                time.sleep(.12)
        self.verify_focus()

    def verify_focus(self):
        if self.user.GetForegroundWindow() != self.hwnd:
            raise RuntimeError("The test Dora window lost keyboard focus")

    def key(self, vk):
        self.verify_focus()
        scan = self.user.MapVirtualKeyW(vk, 0)
        flags = 1 if 0x25 <= vk <= 0x28 else 0
        self.user.keybd_event(vk, scan, flags, 0)
        time.sleep(.07)
        self.user.keybd_event(vk, scan, flags | 2, 0)

    def click(self, location, log):
        self.verify_focus()
        bounds = win.RECT()
        assert self.user.GetClientRect(self.hwnd, ct.byref(bounds))
        x, y = location
        assert 0 < x < 1 and 0 < y < 1
        point = win.POINT(round(x * bounds.right), round(y * bounds.bottom))
        assert self.user.ClientToScreen(self.hwnd, ct.byref(point))
        assert self.user.SetCursorPos(point.x, point.y)
        deadline = time.monotonic() + 2
        while time.monotonic() < deadline:
            _, _, mouse = read_log(log)
            if mouse and max(abs(a-b) for a,b in zip(location,mouse)) < .008:
                break
            time.sleep(.035)
        else:
            raise RuntimeError(f"Dora did not receive the pointer at {location}; last input was {mouse}")
        time.sleep(.12)
        self.verify_focus()
        self.user.mouse_event(2, 0, 0, 0, 0)
        time.sleep(.06)
        self.user.mouse_event(4, 0, 0, 0, 0)


def read_log(path):
    state, points, mouse = None, {}, None
    content = path.read_text(encoding="utf-8", errors="replace")
    if any(error in content for error in ("[error]", "could not triangulate", "requires at least")):
        raise RuntimeError(content[-4500:])
    for line in content.splitlines():
        if "YONGCHANG_MENU: " in line:
            state = line.split("YONGCHANG_MENU: ", 1)[1]
        elif "YONGCHANG_POINT: " in line:
            name, x, y = line.split("YONGCHANG_POINT: ", 1)[1].split()
            points[name] = (float(x), float(y))
        elif "YONGCHANG_MOUSE: " in line:
            mouse = tuple(map(float,line.split("YONGCHANG_MOUSE: ",1)[1].split()))
    return state, points, mouse


def wait_for(log, expected, timeout=4):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        state, points, _ = read_log(log)
        if state == expected:
            print(state)
            return points
        time.sleep(.045)
    state, points, mouse = read_log(log)
    recent = [line for line in log.read_text(encoding="utf-8").splitlines() if "YONGCHANG_TAP" in line]
    raise RuntimeError(f"Expected {expected}, got {state}; mouse={mouse}; points={points}; taps={recent[-5:]}")


def export(frames, path):
    from PIL import Image

    # The last asynchronous image can still be writing when the final state is reported.
    files = sorted(frames.glob("*.png"))[:-1]
    assert len(files) >= 35
    moments = [int(name.stem.split("-")[-1]) for name in files]
    images = []
    for file in files:
        with Image.open(file) as image:
            image.thumbnail((880,495),Image.Resampling.LANCZOS)
            images.append(image.convert("RGB").quantize(colors=192))
    duration = [max(80,b-a) for a,b in zip(moments,moments[1:])]+[850]
    images[0].save(path,save_all=True,append_images=images[1:],duration=duration,loop=0)
    print(f"Saved {len(images)} native-input gameplay frames to {path}")


def run(engine, recording):
    with tempfile.TemporaryDirectory(prefix="yongchang-menu-") as directory:
        folder = Path(directory)
        frames = stage(folder, recording)
        log = folder / "menu.log"
        with log.open("wb") as stream:
            process = subprocess.Popen([str(engine),"--asset",str(folder)],cwd=engine.parent,
                                       stdout=stream,stderr=subprocess.STDOUT)
            try:
                wait_for(log,"TITLE START",12)
                native = NativeInput(process.pid)

                def key(vk, expected, timeout=4):
                    native.key(vk)
                    points = wait_for(log, expected, timeout)
                    if recording:
                        time.sleep(.29)
                    return points

                if recording:
                    time.sleep(.55)
                key(0x28,"TITLE ENDLESS")
                key(0x28,"TITLE TRAINING")
                # First mode entry waits for the combat texture and sound cache.
                key(0x0D,"TRAINING PLAY 2 0",timeout=45)
                key(0x32,"TRAINING PLAY 2 3")
                key(0x1B,"TRAINING RESUME")
                key(0x27,"TRAINING HOME")
                key(0x25,"TRAINING RESUME")
                key(0x0D,"TRAINING PLAY 2 3")
                key(0x1B,"TRAINING RESUME")
                key(0x27,"TRAINING HOME")
                key(0x0D,"TITLE START")
                _, points, _ = read_log(log)
                native.click(points["training"],log)
                wait_for(log,"TRAINING PLAY 2 0")
                points = key(0x1B,"TRAINING RESUME")
                native.click(points["resume"],log)
                wait_for(log,"TRAINING PLAY 2 0")
                points = key(0x1B,"TRAINING RESUME")
                native.click(points["home"],log)
                points = wait_for(log,"TITLE START")
                native.click(points["start"],log)
                points=wait_for(log,"TITLE STORY_MENU")
                native.click(points["newGame"],log)
                points=wait_for(log,"TITLE NEW_SLOTS")
                native.click(points["first"],log)
                wait_for(log,"STORY 1 1")
                points = key(0x0D,"STORY 2 1")
                native.click(points["reader"],log)
                wait_for(log,"STORY 3 1")
                key(0x20,"STORY 3 2")
                if recording:
                    time.sleep(.65)
                    export(frames, recording)
                print("Native keyboard and pointer menu checks passed")
            finally:
                if process.poll() is None:
                    process.terminate()
                    process.wait(timeout=5)


if __name__ == "__main__":
    engine = Path(os.environ["LOCALAPPDATA"]) / "Programs" / "Dora SSR" / "Dora.exe"
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--engine", type=Path, default=engine)
    parser.add_argument("--record", type=Path)
    args = parser.parse_args()
    if not args.engine.is_file():
        parser.error("Dora.exe is missing")
    run(args.engine.resolve(),args.record)
