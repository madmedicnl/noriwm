use knuffel::errors::DecodeError;
use niri_ipc::{ColumnDisplay, SizeChange};

use crate::appearance::{
    Border, FocusRing, InsertHint, Shadow, TabIndicator, DEFAULT_BACKGROUND_COLOR,
};
use crate::utils::{expect_only_children, Flag, MergeWith};
use crate::{BorderRule, Color, FloatOrInt, InsertHintPart, ShadowRule, TabIndicatorPart};

#[derive(Debug, Clone, PartialEq)]
pub struct Layout {
    pub focus_ring: FocusRing,
    pub border: Border,
    pub shadow: Shadow,
    pub tab_indicator: TabIndicator,
    pub insert_hint: InsertHint,
    pub preset_column_widths: Vec<PresetSize>,
    pub default_column_width: Option<PresetSize>,
    pub preset_window_heights: Vec<PresetSize>,
    pub center_focused_column: CenterFocusedColumn,
    pub always_center_single_column: bool,
    pub empty_workspace_above_first: bool,
    pub default_column_display: ColumnDisplay,
    pub gaps: f64,
    pub struts: Struts,
    pub background_color: Color,
    pub fullscreen_backdrop_color: Color,
    pub titlebar: Titlebar,
    pub master_stack: MasterStack,
}

impl Default for Layout {
    fn default() -> Self {
        Self {
            focus_ring: FocusRing::default(),
            border: Border::default(),
            shadow: Shadow::default(),
            tab_indicator: TabIndicator::default(),
            insert_hint: InsertHint::default(),
            preset_column_widths: vec![
                PresetSize::Proportion(1. / 3.),
                PresetSize::Proportion(0.5),
                PresetSize::Proportion(2. / 3.),
            ],
            default_column_width: Some(PresetSize::Proportion(0.5)),
            center_focused_column: CenterFocusedColumn::Never,
            always_center_single_column: false,
            empty_workspace_above_first: false,
            default_column_display: ColumnDisplay::Normal,
            gaps: 16.,
            struts: Struts::default(),
            preset_window_heights: vec![
                PresetSize::Proportion(1. / 3.),
                PresetSize::Proportion(0.5),
                PresetSize::Proportion(2. / 3.),
            ],
            background_color: DEFAULT_BACKGROUND_COLOR,
            fullscreen_backdrop_color: Color::from_array_unpremul([0., 0., 0., 1.]),
            titlebar: Titlebar::default(),
            master_stack: MasterStack::default(),
        }
    }
}

impl MergeWith<LayoutPart> for Layout {
    fn merge_with(&mut self, part: &LayoutPart) {
        merge!(
            (self, part),
            focus_ring,
            border,
            shadow,
            tab_indicator,
            insert_hint,
            always_center_single_column,
            empty_workspace_above_first,
            gaps,
        );

        merge_clone!(
            (self, part),
            preset_column_widths,
            preset_window_heights,
            center_focused_column,
            default_column_display,
            struts,
            background_color,
            fullscreen_backdrop_color,
        );

        merge!((self, part), titlebar, master_stack);

        if let Some(x) = part.default_column_width {
            self.default_column_width = x.0;
        }

        if self.preset_column_widths.is_empty() {
            self.preset_column_widths = Layout::default().preset_column_widths;
        }

        if self.preset_window_heights.is_empty() {
            self.preset_window_heights = Layout::default().preset_window_heights;
        }
    }
}

#[derive(knuffel::Decode, Debug, Default, Clone, PartialEq)]
pub struct LayoutPart {
    #[knuffel(child)]
    pub focus_ring: Option<BorderRule>,
    #[knuffel(child)]
    pub border: Option<BorderRule>,
    #[knuffel(child)]
    pub shadow: Option<ShadowRule>,
    #[knuffel(child)]
    pub tab_indicator: Option<TabIndicatorPart>,
    #[knuffel(child)]
    pub insert_hint: Option<InsertHintPart>,
    #[knuffel(child, unwrap(children))]
    pub preset_column_widths: Option<Vec<PresetSize>>,
    #[knuffel(child)]
    pub default_column_width: Option<DefaultPresetSize>,
    #[knuffel(child, unwrap(children))]
    pub preset_window_heights: Option<Vec<PresetSize>>,
    #[knuffel(child, unwrap(argument))]
    pub center_focused_column: Option<CenterFocusedColumn>,
    #[knuffel(child)]
    pub always_center_single_column: Option<Flag>,
    #[knuffel(child)]
    pub empty_workspace_above_first: Option<Flag>,
    #[knuffel(child, unwrap(argument, str))]
    pub default_column_display: Option<ColumnDisplay>,
    #[knuffel(child, unwrap(argument))]
    pub gaps: Option<FloatOrInt<0, 65535>>,
    #[knuffel(child)]
    pub struts: Option<Struts>,
    #[knuffel(child)]
    pub background_color: Option<Color>,
    #[knuffel(child)]
    pub fullscreen_backdrop_color: Option<Color>,
    #[knuffel(child)]
    pub titlebar: Option<TitlebarPart>,
    #[knuffel(child)]
    pub master_stack: Option<MasterStackPart>,
}

#[derive(Debug, Clone, PartialEq)]
pub struct Titlebar {
    pub height: f64,
    pub peek_height: f64,
    pub background_color: Color,
    pub text_color: Color,
    pub close_color: Color,
    pub close_symbol_color: Color,
    pub border_color: Color,
}

#[derive(knuffel::Decode, Debug, Clone, Default, PartialEq)]
pub struct TitlebarPart {
    #[knuffel(child, unwrap(argument))]
    pub height: Option<FloatOrInt<0, 65535>>,
    #[knuffel(child, unwrap(argument))]
    pub peek_height: Option<FloatOrInt<0, 65535>>,
    #[knuffel(child)]
    pub background_color: Option<Color>,
    #[knuffel(child)]
    pub text_color: Option<Color>,
    #[knuffel(child)]
    pub close_color: Option<Color>,
    #[knuffel(child)]
    pub close_symbol_color: Option<Color>,
    #[knuffel(child)]
    pub border_color: Option<Color>,
}

impl Default for Titlebar {
    fn default() -> Self {
        Self {
            height: 0.,
            peek_height: 2.,
            background_color: Color::from_rgba8_unpremul(0x30, 0x3d, 0x3a, 0xdd),
            text_color: Color::from_rgba8_unpremul(0xff, 0xff, 0xf0, 0xff),
            close_color: Color::from_rgba8_unpremul(0x86, 0x1a, 0x22, 0xff),
            close_symbol_color: Color::from_rgba8_unpremul(0xff, 0xff, 0xf0, 0xff),
            border_color: Color::from_rgba8_unpremul(0xfa, 0xca, 0x30, 0xff),
        }
    }
}

impl MergeWith<TitlebarPart> for Titlebar {
    fn merge_with(&mut self, part: &TitlebarPart) {
        if let Some(height) = part.height {
            self.height = height.0;
        }
        if let Some(peek_height) = part.peek_height {
            self.peek_height = peek_height.0;
        }
        merge_clone!(
            (self, part),
            background_color,
            text_color,
            close_color,
            close_symbol_color,
            border_color,
        );
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct MasterStack {
    /// Maximum number of windows in the stack column. New windows open in a new column to the
    /// right of the stack once it is full.
    pub max_stack_windows: u8,
    /// Whether focusing a stack window automatically promotes it to the master slot.
    pub auto_promote: bool,
}

#[derive(knuffel::Decode, Debug, Clone, Default, PartialEq)]
pub struct MasterStackPart {
    #[knuffel(child, unwrap(argument))]
    pub max_stack_windows: Option<u8>,
    #[knuffel(child)]
    pub auto_promote: Option<Flag>,
}

impl Default for MasterStack {
    fn default() -> Self {
        Self {
            max_stack_windows: 3,
            auto_promote: true,
        }
    }
}

impl MergeWith<MasterStackPart> for MasterStack {
    fn merge_with(&mut self, part: &MasterStackPart) {
        if let Some(max_stack_windows) = part.max_stack_windows {
            self.max_stack_windows = max_stack_windows.max(1);
        }
        merge!((self, part), auto_promote);
    }
}

#[derive(knuffel::Decode, Debug, Clone, Copy, PartialEq)]
pub enum PresetSize {
    Proportion(#[knuffel(argument)] f64),
    Fixed(#[knuffel(argument)] i32),
}

impl From<PresetSize> for SizeChange {
    fn from(value: PresetSize) -> Self {
        match value {
            PresetSize::Proportion(prop) => SizeChange::SetProportion(prop * 100.),
            PresetSize::Fixed(fixed) => SizeChange::SetFixed(fixed),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct DefaultPresetSize(pub Option<PresetSize>);

#[derive(knuffel::Decode, Debug, Default, Clone, Copy, PartialEq)]
pub struct Struts {
    #[knuffel(child, unwrap(argument), default)]
    pub left: FloatOrInt<-65535, 65535>,
    #[knuffel(child, unwrap(argument), default)]
    pub right: FloatOrInt<-65535, 65535>,
    #[knuffel(child, unwrap(argument), default)]
    pub top: FloatOrInt<-65535, 65535>,
    #[knuffel(child, unwrap(argument), default)]
    pub bottom: FloatOrInt<-65535, 65535>,
}

#[derive(knuffel::DecodeScalar, Debug, Default, PartialEq, Eq, Clone, Copy)]
pub enum CenterFocusedColumn {
    /// Focusing a column will not center the column.
    #[default]
    Never,
    /// The focused column will always be centered.
    Always,
    /// Focusing a column will center it if it doesn't fit on the screen together with the
    /// previously focused column.
    OnOverflow,
}

impl<S> knuffel::Decode<S> for DefaultPresetSize
where
    S: knuffel::traits::ErrorSpan,
{
    fn decode_node(
        node: &knuffel::ast::SpannedNode<S>,
        ctx: &mut knuffel::decode::Context<S>,
    ) -> Result<Self, DecodeError<S>> {
        expect_only_children(node, ctx);

        let mut children = node.children();

        if let Some(child) = children.next() {
            if let Some(unwanted_child) = children.next() {
                ctx.emit_error(DecodeError::unexpected(
                    unwanted_child,
                    "node",
                    "expected no more than one child",
                ));
            }
            PresetSize::decode_node(child, ctx).map(Some).map(Self)
        } else {
            Ok(Self(None))
        }
    }
}
