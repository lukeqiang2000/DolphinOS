//! DolphinOS 键盘布局选择器（Slint）。
//!
//! 由 dolphin-calamares 启动器在拉起 Calamares 之前运行：labwc 的
//! 键位在会话启动时由 XKB_DEFAULT_* 定死、运行时无法切换，所以布局
//! 必须先在这里选好，启动器据此改写 /etc/default/keyboard 并重启
//! 图形会话，新会话里的安装器从一开始就按所选布局收键。
//!
//! 布局数据与 Calamares 同源：解析 xkeyboard-config 的 evdev.xml
//! （布局名/说明/变体）。确认选择后向标准输出打印一行
//! 「布局<TAB>变体」并以退出码 0 结束；取消则以 1 结束、无输出。

use slint::{ModelRc, VecModel};
use std::cell::RefCell;
use std::io::Write;
use std::rc::Rc;

slint::include_modules!();

#[derive(Clone, Debug)]
struct Variant {
    name: String,
    desc: String,
}

#[derive(Clone, Debug)]
struct Layout {
    name: String,
    desc: String,
    variants: Vec<Variant>,
}

fn unescape_xml(s: &str) -> String {
    s.replace("&lt;", "<")
        .replace("&gt;", ">")
        .replace("&quot;", "\"")
        .replace("&apos;", "'")
        .replace("&amp;", "&")
}

/// 取一段 XML 里第一个 <tag>...</tag> 的文本内容。
fn first_tag_text(xml: &str, tag: &str) -> Option<String> {
    let open = format!("<{tag}>");
    let close = format!("</{tag}>");
    let start = xml.find(&open)? + open.len();
    let end = xml[start..].find(&close)? + start;
    Some(unescape_xml(xml[start..end].trim()))
}

/// 把 xml 按 <marker>...</marker> 切成若干块（不含标记本身）。
fn blocks<'a>(xml: &'a str, marker: &str) -> Vec<&'a str> {
    let open = format!("<{marker}>");
    let close = format!("</{marker}>");
    let mut out = Vec::new();
    let mut rest = xml;
    while let Some(s) = rest.find(&open) {
        let after = &rest[s + open.len()..];
        match after.find(&close) {
            Some(e) => {
                out.push(&after[..e]);
                rest = &after[e + close.len()..];
            }
            None => break,
        }
    }
    out
}

fn parse_evdev_xml(xml: &str) -> Vec<Layout> {
    let mut layouts = Vec::new();
    for block in blocks(xml, "layout") {
        // 变体在 <variantList> 里，先整段摘出来单独解析，剩下的取
        // 布局自身的 name/description（第一个即是，避免误取变体的）。
        let (main_part, variant_part) = match block.find("<variantList>") {
            Some(i) => (&block[..i], &block[i..]),
            None => (block, ""),
        };
        let name = match first_tag_text(main_part, "name") {
            Some(n) if !n.is_empty() => n,
            _ => continue,
        };
        let desc = first_tag_text(main_part, "description").unwrap_or_else(|| name.clone());
        let mut variants = Vec::new();
        for vblock in blocks(variant_part, "variant") {
            if let Some(vname) = first_tag_text(vblock, "name") {
                if vname.is_empty() {
                    continue;
                }
                let vdesc = first_tag_text(vblock, "description").unwrap_or_else(|| vname.clone());
                variants.push(Variant { name: vname, desc: vdesc });
            }
        }
        layouts.push(Layout { name, desc, variants });
    }
    layouts.sort_by(|a, b| a.desc.to_lowercase().cmp(&b.desc.to_lowercase()));
    layouts
}

fn fallback_layouts() -> Vec<Layout> {
    let raw: &[(&str, &str)] = &[
        ("us", "English (US)"),
        ("gb", "English (UK)"),
        ("de", "German"),
        ("fr", "French"),
        ("es", "Spanish"),
        ("it", "Italian"),
        ("pt", "Portuguese"),
        ("nl", "Dutch"),
        ("be", "Belgian"),
        ("ch", "German (Switzerland)"),
        ("at", "German (Austria)"),
        ("sv", "Swedish"),
        ("no", "Norwegian"),
        ("dk", "Danish"),
        ("fi", "Finnish"),
        ("pl", "Polish"),
        ("cz", "Czech"),
        ("sk", "Slovak"),
        ("hu", "Hungarian"),
        ("ru", "Russian"),
        ("ua", "Ukrainian"),
        ("tr", "Turkish"),
        ("il", "Hebrew"),
        ("ara", "Arabic"),
        ("jp", "Japanese"),
        ("kr", "Korean"),
        ("cn", "Chinese"),
        ("tw", "Chinese (Taiwan)"),
        ("in", "Indian"),
        ("br", "Portuguese (Brazil)"),
        ("latam", "Spanish (Latin American)"),
        ("ca", "French (Canada)"),
    ];
    raw.iter()
        .map(|(name, desc)| Layout {
            name: name.to_string(),
            desc: desc.to_string(),
            variants: Vec::new(),
        })
        .collect()
}

fn load_layouts() -> Vec<Layout> {
    for path in [
        "/usr/share/X11/xkb/rules/evdev.xml",
        "/usr/share/xkeyboard-config-2/rules/evdev.xml",
    ] {
        if let Ok(xml) = std::fs::read_to_string(path) {
            let layouts = parse_evdev_xml(&xml);
            if !layouts.is_empty() {
                return layouts;
            }
        }
    }
    fallback_layouts()
}

/// 读 /etc/default/keyboard 里当前的 XKBLAYOUT / XKBVARIANT（会话启动
/// 时用的就是这份），用作预选，让「不换布局」的用户一键确认即可。
fn current_selection() -> (String, String) {
    let mut layout = String::new();
    let mut variant = String::new();
    if let Ok(text) = std::fs::read_to_string("/etc/default/keyboard") {
        for line in text.lines() {
            if let Some(v) = line.strip_prefix("XKBLAYOUT=") {
                layout = v.trim().trim_matches('"').trim_matches('\'').to_string();
            } else if let Some(v) = line.strip_prefix("XKBVARIANT=") {
                variant = v.trim().trim_matches('"').trim_matches('\'').to_string();
            }
        }
    }
    (layout, variant)
}

struct State {
    layouts: Vec<Layout>,
    /// 当前过滤后可见的布局下标（指向 layouts）。
    visible: Vec<usize>,
    /// 选中的布局（layouts 下标）。
    selected_layout: Option<usize>,
    /// 选中的变体名；空串＝Default。
    selected_variant: String,
}

fn layout_items(state: &State) -> ModelRc<slint::SharedString> {
    ModelRc::new(VecModel::from(
        state
            .visible
            .iter()
            .map(|&i| {
                let l = &state.layouts[i];
                slint::SharedString::from(format!("{} ({})", l.desc, l.name).as_str())
            })
            .collect::<Vec<_>>(),
    ))
}

fn variant_items(state: &State) -> ModelRc<slint::SharedString> {
    let mut items = vec![slint::SharedString::from("Default")];
    if let Some(li) = state.selected_layout {
        for v in &state.layouts[li].variants {
            items.push(slint::SharedString::from(format!("{} ({})", v.desc, v.name).as_str()));
        }
    }
    ModelRc::new(VecModel::from(items))
}

fn refresh_lists(ui: &AppWindow, state: &State) {
    ui.set_layout_items(layout_items(state));
    ui.set_variant_items(variant_items(state));
    let layout_pos = state
        .selected_layout
        .and_then(|li| state.visible.iter().position(|&v| v == li))
        .map(|p| p as i32)
        .unwrap_or(-1);
    ui.set_layout_index(layout_pos);
    let variant_pos = match state.selected_layout {
        Some(li) => {
            if state.selected_variant.is_empty() {
                0
            } else {
                state.layouts[li]
                    .variants
                    .iter()
                    .position(|v| v.name == state.selected_variant)
                    .map(|p| p as i32 + 1)
                    .unwrap_or(0)
            }
        }
        None => 0,
    };
    ui.set_variant_index(variant_pos);
    match state.selected_layout {
        Some(li) => {
            let l = &state.layouts[li];
            let vtext = if state.selected_variant.is_empty() {
                "Default".to_string()
            } else {
                state.selected_variant.clone()
            };
            ui.set_status_text(
                format!("已选 · Selected: {} ({}) / {}", l.desc, l.name, vtext).into(),
            );
        }
        None => ui.set_status_text("请选择布局 · Pick a layout".into()),
    }
}

fn main() -> Result<(), slint::PlatformError> {
    let layouts = load_layouts();
    let (cur_layout, cur_variant) = current_selection();
    let preselected = layouts.iter().position(|l| l.name == cur_layout);
    let state = Rc::new(RefCell::new(State {
        visible: (0..layouts.len()).collect(),
        selected_layout: preselected,
        selected_variant: if preselected.is_some() { cur_variant } else { String::new() },
        layouts,
    }));

    let ui = AppWindow::new()?;
    refresh_lists(&ui, &state.borrow());

    {
        let state_ref = state.clone();
        let weak = ui.as_weak();
        ui.on_search_edited(move |text| {
            let mut st = state_ref.borrow_mut();
            let needle = text.trim().to_lowercase();
            st.visible = st
                .layouts
                .iter()
                .enumerate()
                .filter(|(_, l)| {
                    needle.is_empty()
                        || l.desc.to_lowercase().contains(&needle)
                        || l.name.to_lowercase().contains(&needle)
                })
                .map(|(i, _)| i)
                .collect();
            if let Some(ui) = weak.upgrade() {
                refresh_lists(&ui, &st);
            }
        });
    }
    {
        let state_ref = state.clone();
        let weak = ui.as_weak();
        ui.on_layout_picked(move |visible_idx| {
            let mut st = state_ref.borrow_mut();
            if let Some(&li) = st.visible.get(visible_idx.max(0) as usize) {
                st.selected_layout = Some(li);
                st.selected_variant = String::new();
            }
            if let Some(ui) = weak.upgrade() {
                refresh_lists(&ui, &st);
            }
        });
    }
    {
        let state_ref = state.clone();
        let weak = ui.as_weak();
        ui.on_variant_picked(move |variant_idx| {
            let mut st = state_ref.borrow_mut();
            if let Some(li) = st.selected_layout {
                st.selected_variant = if variant_idx <= 0 {
                    String::new()
                } else {
                    st.layouts[li]
                        .variants
                        .get((variant_idx - 1) as usize)
                        .map(|v| v.name.clone())
                        .unwrap_or_default()
                };
            }
            if let Some(ui) = weak.upgrade() {
                refresh_lists(&ui, &st);
            }
        });
    }
    {
        let state_ref = state.clone();
        ui.on_confirm(move || {
            let st = state_ref.borrow();
            if let Some(li) = st.selected_layout {
                let l = &st.layouts[li];
                let mut out = std::io::stdout().lock();
                let _ = writeln!(out, "{}\t{}", l.name, st.selected_variant);
                let _ = out.flush();
                std::process::exit(0);
            }
        });
    }
    ui.on_cancel(|| std::process::exit(1));

    ui.run()
}
