# -*- coding: utf-8 -*-
"""
make_waveforms.py — 用 GTKWave 3.3.100（浅色主题 light.gtkwaverc）打开 GHDL 仿真产生的 VCD，
经 GTKWave 自带 "File -> Print To File (PostScript)" 导出矢量 PS，再用 Ghostscript / PyMuPDF
转成紧凑的 PDF 与 SVG（白底、矢量）。

用法（任意目录）：
    python tools/wave_gtk/make_waveforms.py            # 全部
    python tools/wave_gtk/make_waveforms.py cnt10 ...  # 指定图
"""
import os
import sys
import time
import shutil
import subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'pylibs'))
import fitz  # noqa: E402
from PIL import Image, ImageOps  # noqa: E402

GW = 'C:/tools/gtkwave/gtkwave64/bin/gtkwave.exe'
GS = 'C:/Program Files/gs/gs10.08.1/bin/gswin64c.exe'
WAVE = os.path.join(ROOT, 'sim', 'wave')
OUT = os.path.join(ROOT, 'docs', 'waveforms')
TMP = os.path.join(HERE, '_out')
BASE_RC = open(os.path.join(HERE, 'light.gtkwaverc')).read()

WIN_W = 1500
ROW_H = 24
HEAD_H = 24

FS = 1000000          # GHDL VCD: 1 ns = 1e6 ticks (timescale 1 fs)
NS = 1                # 自定义 VCD: 1 ns = 1 tick  (timescale 1 ns)


def F(key, vcd, sigs, t0, t1, unit=FS, win_w=WIN_W, tail=1.04, note=''):
    """一条图配置：t0/t1 单位 ns；sigs 为 GTKWave 层次名（点分）；tail 为右侧留白系数（避免末端刻度被页边裁掉）。"""
    return dict(key=key, vcd=vcd, sigs=sigs, t0=int(round(t0 * unit)),
                t1=int(round((t0 + (t1 - t0) * tail) * unit)),
                win_w=win_w, note=note)


FIGURES = [
    # ---------------- clk_div (VCD timescale = 1 ns)
    F('clk_div', 'tb_clk_div.vcd',
      ['EN_100HZ', 'TONE'], 0, 20e6, NS, note='20 ms 全程：EN_100HZ 每 10 ms 一个 20 ns 脉冲；TONE 每 1 ms 翻转'),
    F('clk_div_1s', 'tb_clk_div.vcd',
      ['CLK', 'EN_1HZ', 'EN_100HZ', 'TONE'], 999998900, 1000001100, NS, note='t = 1 s 附近 2.2 µs 放大'),
    F('clk_div_pause', 'tb_clk_div_pause.vcd',
      ['PAUSE', 'CLK', 'EN_1HZ', 'EN_100HZ', 'TONE'], 999998900, 1000001100, NS, note='PAUSE=1 屏蔽 EN_1HZ'),
    # ---------------- debounce
    F('debounce', 'tb_debounce.vcd',
      ['KEY_N', 'KEY_P'], 0, 70e6, NS, tail=1.08, note='0~70 ms 全程'),
    F('debounce_glitch', 'tb_debounce.vcd',
      ['KEY_N', 'KEY_P'], 400e3, 2200e3, NS, note='0.4~2.2 ms 抖动毛刺'),
    F('debounce_pulse', 'tb_debounce.vcd',
      ['CLK', 'KEY_N', 'KEY_P'], 21999000, 22001100, NS, note='t≈22 ms 单周期脉冲'),
    F('debounce_release', 'tb_debounce.vcd',
      ['CLK', 'KEY_N', 'KEY_P'], 24999000, 25001100, NS, note='t=25 ms 松开不产生脉冲'),
    # ---------------- counters
    F('cnt10', 'tb_cnt10.vcd',
      ['clk', 'en', 'load', 'din', 'q', 'cout'], 0, 800),
    F('cnt6', 'tb_cnt6.vcd',
      ['clk', 'en', 'load', 'din', 'q', 'cout'], 0, 520),
    F('cnt60_count', 'tb_cnt60.vcd',
      ['clk', 'en', 'load', 'din', 'q', 'cout'], 0, 468, tail=1.0, note='00~20 计数段'),
    F('cnt60_wrap', 'tb_cnt60.vcd',
      ['clk', 'en', 'load', 'din', 'q', 'cout'], 1230, 1600, tail=1.0, note='59→00 回绕与 1410 ns 预置 57'),
    F('cnt24_count', 'tb_cnt24.vcd',
      ['clk', 'en', 'load', 'din', 'q', 'cout'], 0, 465, tail=1.0, note='00~20 计数段'),
    F('cnt24_preload', 'tb_cnt24.vcd',
      ['clk', 'en', 'load', 'din', 'q', 'cout'], 660, 860, note='710 ns 预置 23、750 ns 回绕'),
    F('cnt12', 'tb_cnt12.vcd',
      ['clk', 'en', 'load', 'din', 'q', 'cout'], 0, 640),
    # ---------------- stopwatch
    F('stopwatch_start', 'tb_stopwatch.vcd',
      ['clk', 'run', 'en100', 'dut.cc_lo', 'dut.cc_hi', 'dut.ss', 'dut.mm'], 0, 428, tail=1.0),
    F('stopwatch_pause', 'tb_stopwatch.vcd',
      ['clk', 'run', 'dut.cc_lo', 'dut.cc_hi', 'dut.ss', 'dut.mm'], 1960, 2250),
    F('stopwatch_reset', 'tb_stopwatch.vcd',
      ['clk', 'reset', 'run', 'dut.cc_lo', 'dut.cc_hi', 'dut.ss', 'dut.mm'], 125020, 125428, tail=1.0),
    # ---------------- comb / reg
    F('time_cmp', 'tb_time_cmp.vcd',
      ['cur_h', 'cur_m', 'set_h', 'set_m', 'eq'], 0, 340, tail=1.08),
    F('mux_12_24', 'tb_mux_12_24.vcd',
      ['h24', 'h12', 'sel', 'y'], 0, 400),
    F('seg7_dec', 'tb_seg7_dec.vcd',
      ['bcd', 'seg'], 0, 300, tail=1.133),
    F('disp_sel', 'tb_disp_sel.vcd',
      ['sel', 'hour', 'min', 'sec', 'sw_q', 'd5', 'd4', 'd3', 'd2', 'd1', 'd0'], 0, 240, tail=1.0625),
    F('alarm_reg', 'tb_alarm_reg.vcd',
      ['clk', 'load_ah', 'din_ah', 'load_am', 'din_am', 'ah', 'am'], 0, 320),
    F('led_ctrl', 'tb_led_ctrl.vcd',
      ['eq', 'tone', 'led', 'beep'], 0, 450),
    # ---------------- key_ctrl (VCD timescale = 1 ns)
    F('key_ctrl_mode', 'tb_key_ctrl.vcd',
      ['KEY0', 'KEY1', 'KEY2', 'KEY3', 'PAUSE', 'SW_RUN', 'SW_RESET'], 0, 594.1e6, NS,
      note='0~594.1 ms 全程'),
    F('key_ctrl_load', 'tb_key_ctrl.vcd',
      ['LOAD_H', 'LOAD_M', 'LOAD_AH', 'LOAD_AM', 'DIN_H', 'DIN_H12', 'DIN_M', 'DIN_AH', 'DIN_AM'],
      0, 594.1e6, NS, note='0~594.1 ms 全程'),
    F('key_ctrl_pulse', 'tb_key_ctrl.vcd',
      ['CLK', 'LOAD_H', 'DIN_H', 'DIN_H12'], 64.1e6 + 43, 64.1e6 + 146, NS, tail=1.0, note='t = 64.1 ms 附近 103 ns 放大'),
]


def run_gtkwave(fig, ps_path):
    scope = fig['vcd'][:-4]
    sigs = ' '.join('%s.%s' % (scope, s) for s in fig['sigs'])
    n = len(fig['sigs'])
    win_h = 160 + ROW_H * (n + 1)
    rc = BASE_RC + '\ninitial_window_x %d\ninitial_window_y %d\n' % (fig['win_w'], win_h)
    rc_path = os.path.join(TMP, 'run.rc')
    tcl_path = os.path.join(TMP, 'run.tcl')
    open(rc_path, 'w').write(rc)
    tcl = ('gtkwave::addSignalsFromList [list %s]\n'
           'gtkwave::setZoomRangeTimes %d %d\n'
           'gtkwave::/File/Print_To_File PS {Letter (8.5" x 11")} Minimal "%s"\n'
           % (sigs, fig['t0'], fig['t1'], ps_path.replace('\\', '/')))
    open(tcl_path, 'w').write(tcl)
    if os.path.exists(ps_path):
        os.remove(ps_path)
    p = subprocess.Popen([GW, '-r', rc_path, '-S', tcl_path, os.path.join(WAVE, fig['vcd'])],
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    t0 = time.time()
    ok = False
    while time.time() - t0 < 15:
        if os.path.exists(ps_path) and os.path.getsize(ps_path) > 500:
            time.sleep(0.2)
            ok = True
            break
        if p.poll() is not None:
            break
        time.sleep(0.1)
    try:
        p.kill()
    except Exception:
        pass
    try:
        p.wait(timeout=3)
    except Exception:
        pass
    return ok


def convert(fig):
    key = fig['key']
    ps = os.path.join(TMP, key + '.ps')
    raw = os.path.join(TMP, key + '_raw.pdf')
    if not run_gtkwave(fig, ps):
        return None
    subprocess.run([GS, '-q', '-dNOPAUSE', '-dBATCH', '-dSAFER', '-sDEVICE=pdfwrite',
                    '-dEPSCrop', '-sOutputFile=' + raw, ps], check=True)
    doc = fitz.open(raw)
    page = doc[0]
    page.set_rotation(90)         # 横放显示，在显示坐标系里计算内容包围盒
    dpi = 200
    pix = page.get_pixmap(dpi=dpi, colorspace=fitz.csRGB, alpha=False)
    im = Image.frombytes('RGB', (pix.width, pix.height), pix.samples)
    g = im.convert('L')
    mask = g.point(lambda v: 255 if v < 246 else 0)
    bbox = mask.getbbox()
    if bbox is None:
        return None
    # 底部：只认深色墨迹（忽略浅灰网格线与左右边框），按“真正有信号的行”确定下边界
    w, h = mask.size
    dark = g.point(lambda v: 255 if v < 120 else 0)
    left_cut = int(w * 0.04)
    right_cut = w - int(w * 0.02)
    y_last = 0
    for y in range(h - 1, -1, -1):
        if dark.crop((left_cut, y, right_cut, y + 1)).getbbox() is not None:
            y_last = y
            break
    pad = 7.0  # pt
    k = 72.0 / dpi
    x0, y0, x1, y1 = bbox[0] * k, bbox[1] * k, bbox[2] * k, (y_last + 1) * k
    rd = fitz.Rect(max(0, x0 - pad), max(0, y0 - pad), min(page.rect.width, x1 + pad), min(page.rect.height, y1 + pad))
    r = rd * page.derotation_matrix      # 显示坐标 -> 未旋转坐标（CropBox 必须落在 MediaBox 内）
    r.normalize()
    r = fitz.Rect(r.x0, r.y0, r.x1, r.y1) & page.mediabox
    page.set_rotation(0)
    page.set_cropbox(r)
    page.set_rotation(90)         # 横放显示
    pr = page.rect
    pdf_out = os.path.join(OUT, key + '.pdf')
    doc.save(pdf_out, garbage=4, deflate=True)
    # 预览 PNG
    pix2 = page.get_pixmap(dpi=200, colorspace=fitz.csRGB, alpha=False)
    png_dir = os.path.join(OUT, 'png')
    os.makedirs(png_dir, exist_ok=True)
    im2 = Image.frombytes('RGB', (pix2.width, pix2.height), pix2.samples)
    im2.save(os.path.join(png_dir, key + '.png'), optimize=True)
    # 矢量 SVG
    try:
        svg = page.get_svg_image(text_as_path=False)
    except TypeError:
        svg = page.get_svg_image()
    open(os.path.join(OUT, key + '.svg'), 'w', encoding='utf-8').write(svg)
    doc.close()
    return (im2.size, pr)


def main():
    only = set(sys.argv[1:])
    os.makedirs(TMP, exist_ok=True)
    os.makedirs(OUT, exist_ok=True)
    for fig in FIGURES:
        if only and fig['key'] not in only:
            continue
        res = convert(fig)
        if res is None:
            print('%-20s FAILED' % fig['key'])
        else:
            (w, h), r = res
            print('%-20s -> %s.pdf / .svg / png/%s.png  (%dx%d px, %.0fx%.0f pt)'
                  % (fig['key'], fig['key'], fig['key'], w, h, r.width, r.height))


if __name__ == '__main__':
    main()
