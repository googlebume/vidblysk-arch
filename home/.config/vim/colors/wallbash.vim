" Name:         wallbash
" Description:  wallbash template
" Author:       The HyDE Project
" License:      Same as Vim
" Last Change:  April 2025

if exists('g:loaded_wallbash') | finish | endif
let g:loaded_wallbash = 1


" Detect background based on terminal colors
if $BACKGROUND =~# 'light'
  set background=light
else
  set background=dark
endif

" hi clear
let g:colors_name = 'wallbash'

let s:t_Co = &t_Co

" Terminal color setup
if (has('termguicolors') && &termguicolors) || has('gui_running')
  let s:is_dark = &background == 'dark'

  " Define terminal colors based on the background
  if s:is_dark
    let g:terminal_ansi_colors = ['F159BC', '656AA3', 'C27AA9', 'AA7AC2',
                                \ 'A36588', 'CD9AE6', 'E69ACB', 'FFFFFF',
                                \ 'E41A8B', '7A80C2', 'E69ACB', 'D9AAF0',
                                \ 'C27AA2', 'D9AAF0', 'F0AAD7', '0D100E']
  else
    " Lighter colors for light theme
    let g:terminal_ansi_colors = ['0D100E', '9AA0E6', 'F0AAD7', 'D9AAF0',
                                \ 'E69AC4', 'EECCFF', 'FFCCED', '622D7C',
                                \ 'FFFFFF', 'AAB0F0', 'FFCCED', 'EECCFF',
                                \ 'F0AAD1', 'EECCFF', 'FFCCED', 'F159BC']
  endif

  " Nvim uses g:terminal_color_{0-15} instead
  for i in range(g:terminal_ansi_colors->len())
    let g:terminal_color_{i} = g:terminal_ansi_colors[i]
  endfor
endif

      " For Neovim compatibility
      if has('nvim')
        " Set Neovim specific terminal colors
        let g:terminal_color_0 = '#' . g:terminal_ansi_colors[0]
        let g:terminal_color_1 = '#' . g:terminal_ansi_colors[1]
        let g:terminal_color_2 = '#' . g:terminal_ansi_colors[2]
        let g:terminal_color_3 = '#' . g:terminal_ansi_colors[3]
        let g:terminal_color_4 = '#' . g:terminal_ansi_colors[4]
        let g:terminal_color_5 = '#' . g:terminal_ansi_colors[5]
        let g:terminal_color_6 = '#' . g:terminal_ansi_colors[6]
        let g:terminal_color_7 = '#' . g:terminal_ansi_colors[7]
        let g:terminal_color_8 = '#' . g:terminal_ansi_colors[8]
        let g:terminal_color_9 = '#' . g:terminal_ansi_colors[9]
        let g:terminal_color_10 = '#' . g:terminal_ansi_colors[10]
        let g:terminal_color_11 = '#' . g:terminal_ansi_colors[11]
        let g:terminal_color_12 = '#' . g:terminal_ansi_colors[12]
        let g:terminal_color_13 = '#' . g:terminal_ansi_colors[13]
        let g:terminal_color_14 = '#' . g:terminal_ansi_colors[14]
        let g:terminal_color_15 = '#' . g:terminal_ansi_colors[15]
      endif

" Function to dynamically invert colors for UI elements
function! s:inverse_color(color)
  " This function takes a hex color (without #) and returns its inverse
  " Convert hex to decimal values
  let r = str2nr(a:color[0:1], 16)
  let g = str2nr(a:color[2:3], 16)
  let b = str2nr(a:color[4:5], 16)

  " Calculate inverse (255 - value)
  let r_inv = 255 - r
  let g_inv = 255 - g
  let b_inv = 255 - b

  " Convert back to hex
  return printf('%02x%02x%02x', r_inv, g_inv, b_inv)
endfunction

" Function to be called for selection background
function! InverseSelectionBg()
  if &background == 'dark'
    return 'FFCCED'
  else
    return '522940'
  endif
endfunction

" Add high-contrast dynamic selection highlighting using the inverse color function
augroup WallbashDynamicHighlight
  autocmd!
  " Update selection highlight when wallbash colors change
  autocmd ColorScheme wallbash call s:update_dynamic_highlights()
augroup END

function! s:update_dynamic_highlights()
  let l:bg_color = synIDattr(synIDtrans(hlID('Normal')), 'bg#')
  if l:bg_color != ''
    let l:bg_color = l:bg_color[1:] " Remove # from hex color
    let l:inverse = s:inverse_color(l:bg_color)

    " Apply inverse color to selection highlights
    execute 'highlight! CursorSelection guifg=' . l:bg_color . ' guibg=#' . l:inverse

    " Link dynamic highlights to various selection groups
    highlight! link NeoTreeCursorLine CursorSelection
    highlight! link TelescopeSelection CursorSelection
    highlight! link CmpItemSelected CursorSelection
    highlight! link PmenuSel CursorSelection
    highlight! link WinSeparator VertSplit
  endif
endfunction

" Make selection visible right away for current colorscheme
call s:update_dynamic_highlights()

" Conditional highlighting based on background
if &background == 'dark'
  " Base UI elements with transparent backgrounds
  hi Normal guibg=NONE guifg=#0D100E gui=NONE cterm=NONE
  hi Pmenu guibg=#622D7C guifg=#0D100E gui=NONE cterm=NONE
  hi StatusLine guifg=#0D100E guibg=#622D7C gui=NONE cterm=NONE
  hi StatusLineNC guifg=#EFF2F1 guibg=#E41A8B gui=NONE cterm=NONE
  hi VertSplit guifg=#A3658E guibg=NONE gui=NONE cterm=NONE
  hi LineNr guifg=#A3658E guibg=NONE gui=NONE cterm=NONE
  hi SignColumn guifg=NONE guibg=NONE gui=NONE cterm=NONE
  hi FoldColumn guifg=#EFF2F1 guibg=NONE gui=NONE cterm=NONE

  " NeoTree with transparent background including unfocused state
  hi NeoTreeNormal guibg=NONE guifg=#0D100E gui=NONE cterm=NONE
  hi NeoTreeEndOfBuffer guibg=NONE guifg=#0D100E gui=NONE cterm=NONE
  hi NeoTreeFloatNormal guibg=NONE guifg=#0D100E gui=NONE cterm=NONE
  hi NeoTreeFloatBorder guifg=#A3658E guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeWinSeparator guifg=#E41A8B guibg=NONE gui=NONE cterm=NONE

  " NeoTree with transparent background
  hi NeoTreeNormal guibg=NONE guifg=#0D100E gui=NONE cterm=NONE
  hi NeoTreeEndOfBuffer guibg=NONE guifg=#0D100E gui=NONE cterm=NONE
  hi NeoTreeRootName guifg=#FFCCED guibg=NONE gui=bold cterm=bold

  " TabLine highlighting with complementary accents
  hi TabLine guifg=#EFF2F1 guibg=#622D7C gui=NONE cterm=NONE
  hi TabLineFill guifg=NONE guibg=NONE gui=NONE cterm=NONE
  hi TabLineSel guifg=#F159BC guibg=#FFCCED gui=bold cterm=bold
  hi TabLineSeparator guifg=#A3658E guibg=#622D7C gui=NONE cterm=NONE

  " Interactive elements with dynamic contrast
  hi Search guifg=#E41A8B guibg=#F0AAD7 gui=NONE cterm=NONE
  hi Visual guifg=#E41A8B guibg=#E69ACB gui=NONE cterm=NONE
  hi MatchParen guifg=#E41A8B guibg=#FFCCED gui=bold cterm=bold

  " Menu item hover highlight
  hi CmpItemAbbrMatch guifg=#FFCCED guibg=NONE gui=bold cterm=bold
  hi CmpItemAbbrMatchFuzzy guifg=#F0AAD7 guibg=NONE gui=bold cterm=bold
  hi CmpItemMenu guifg=#EFF2F1 guibg=NONE gui=italic cterm=italic
  hi CmpItemAbbr guifg=#0D100E guibg=NONE gui=NONE cterm=NONE
  hi CmpItemAbbrDeprecated guifg=#FFFFFF guibg=NONE gui=strikethrough cterm=strikethrough

  " Specific menu highlight groups
  hi WhichKey guifg=#FFCCED guibg=NONE gui=NONE cterm=NONE
  hi WhichKeySeparator guifg=#FFFFFF guibg=NONE gui=NONE cterm=NONE
  hi WhichKeyGroup guifg=#E69ACB guibg=NONE gui=NONE cterm=NONE
  hi WhichKeyDesc guifg=#F0AAD7 guibg=NONE gui=NONE cterm=NONE
  hi WhichKeyFloat guibg=#E41A8B guifg=NONE gui=NONE cterm=NONE

  " Selection and hover highlights with inverted colors
  hi CursorColumn guifg=NONE guibg=#622D7C gui=NONE cterm=NONE
  hi Cursor guibg=#0D100E guifg=#F159BC gui=NONE cterm=NONE
  hi lCursor guibg=#0D100E guifg=#F159BC gui=NONE cterm=NONE
  hi CursorIM guibg=#0D100E guifg=#F159BC gui=NONE cterm=NONE
  hi TermCursor guibg=#0D100E guifg=#F159BC gui=NONE cterm=NONE
  hi TermCursorNC guibg=#EFF2F1 guifg=#F159BC gui=NONE cterm=NONE
  hi CursorLine guibg=NONE ctermbg=NONE gui=underline cterm=underline
  hi CursorLineNr guifg=#FFCCED guibg=NONE gui=bold cterm=bold

  hi QuickFixLine guifg=#E41A8B guibg=#E69ACB gui=NONE cterm=NONE
  hi IncSearch guifg=#E41A8B guibg=#FFCCED gui=NONE cterm=NONE
  hi NormalNC guibg=#E41A8B guifg=#EFF2F1 gui=NONE cterm=NONE
  hi Directory guifg=#F0AAD7 guibg=NONE gui=NONE cterm=NONE
  hi WildMenu guifg=#E41A8B guibg=#FFCCED gui=bold cterm=bold

  " Add highlight groups for focused items with inverted colors
  hi CursorLineFold guifg=#FFCCED guibg=#E41A8B gui=NONE cterm=NONE
  hi FoldColumn guifg=#EFF2F1 guibg=NONE gui=NONE cterm=NONE
  hi Folded guifg=#0D100E guibg=#622D7C gui=italic cterm=italic

  " File explorer specific highlights
  hi NeoTreeNormal guibg=NONE guifg=#0D100E gui=NONE cterm=NONE
  hi NeoTreeEndOfBuffer guibg=NONE guifg=#0D100E gui=NONE cterm=NONE
  hi NeoTreeRootName guifg=#FFCCED guibg=NONE gui=bold cterm=bold
  hi NeoTreeFileName guifg=#0D100E guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeFileIcon guifg=#F0AAD7 guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeDirectoryName guifg=#F0AAD7 guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeDirectoryIcon guifg=#F0AAD7 guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeGitModified guifg=#E69ACB guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeGitAdded guifg=#C27AA9 guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeGitDeleted guifg=#656AA3 guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeGitUntracked guifg=#AA7AC2 guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeIndentMarker guifg=#8F577B guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeSymbolicLinkTarget guifg=#E69ACB guibg=NONE gui=NONE cterm=NONE

  " File explorer cursor highlights with strong contrast
  " hi NeoTreeCursorLine guibg=#E69ACB guifg=#F159BC gui=bold cterm=bold
  " hi! link NeoTreeCursor NeoTreeCursorLine
  " hi! link NeoTreeCursorLineSign NeoTreeCursorLine

  " Use wallbash colors for explorer snack in dark mode
  hi WinBar guifg=#0D100E guibg=#622D7C gui=bold cterm=bold
  hi WinBarNC guifg=#EFF2F1 guibg=#E41A8B gui=NONE cterm=NONE
  hi ExplorerSnack guibg=#FFCCED guifg=#F159BC gui=bold cterm=bold
  hi BufferTabpageFill guibg=#F159BC guifg=#FFFFFF gui=NONE cterm=NONE
  hi BufferCurrent guifg=#0D100E guibg=#FFCCED gui=bold cterm=bold
  hi BufferCurrentMod guifg=#0D100E guibg=#E69ACB gui=bold cterm=bold
  hi BufferCurrentSign guifg=#FFCCED guibg=#E41A8B gui=NONE cterm=NONE
  hi BufferVisible guifg=#0D100E guibg=#622D7C gui=NONE cterm=NONE
  hi BufferVisibleMod guifg=#EFF2F1 guibg=#622D7C gui=NONE cterm=NONE
  hi BufferVisibleSign guifg=#E69ACB guibg=#E41A8B gui=NONE cterm=NONE
  hi BufferInactive guifg=#FFFFFF guibg=#E41A8B gui=NONE cterm=NONE
  hi BufferInactiveMod guifg=#A3658E guibg=#E41A8B gui=NONE cterm=NONE
  hi BufferInactiveSign guifg=#A3658E guibg=#E41A8B gui=NONE cterm=NONE

  " Fix link colors to make them more visible
  hi link Hyperlink NONE
  hi link markdownLinkText NONE
  hi Underlined guifg=#FF00FF guibg=NONE gui=bold,underline cterm=bold,underline
  hi Special guifg=#FF00FF guibg=NONE gui=bold cterm=bold
  hi markdownUrl guifg=#FF00FF guibg=NONE gui=underline cterm=underline
  hi markdownLinkText guifg=#FF00FF guibg=NONE gui=bold cterm=bold
  hi htmlLink guifg=#FF00FF guibg=NONE gui=bold,underline cterm=bold,underline

  " Add more direct highlights for badges in markdown
  hi markdownH1 guifg=#FF00FF guibg=NONE gui=bold cterm=bold
  hi markdownLinkDelimiter guifg=#FF00FF guibg=NONE gui=bold cterm=bold
  hi markdownLinkTextDelimiter guifg=#FF00FF guibg=NONE gui=bold cterm=bold
  hi markdownIdDeclaration guifg=#FF00FF guibg=NONE gui=bold cterm=bold
else
  " Light theme with transparent backgrounds
  hi Normal guibg=NONE guifg=#F159BC gui=NONE cterm=NONE
  hi Pmenu guibg=#FFFFFF guifg=#F159BC gui=NONE cterm=NONE
  hi StatusLine guifg=#0D100E guibg=#6D4B7D gui=NONE cterm=NONE
  hi StatusLineNC guifg=#F159BC guibg=#EFF2F1 gui=NONE cterm=NONE
  hi VertSplit guifg=#6D4B7D guibg=NONE gui=NONE cterm=NONE
  hi LineNr guifg=#6D4B7D guibg=NONE gui=NONE cterm=NONE
  hi SignColumn guifg=NONE guibg=NONE gui=NONE cterm=NONE
  hi FoldColumn guifg=#E41A8B guibg=NONE gui=NONE cterm=NONE

  " NeoTree with transparent background including unfocused state
  hi NeoTreeNormal guibg=NONE guifg=#F159BC gui=NONE cterm=NONE
  hi NeoTreeEndOfBuffer guibg=NONE guifg=#F159BC gui=NONE cterm=NONE
  hi NeoTreeFloatNormal guibg=NONE guifg=#F159BC gui=NONE cterm=NONE
  hi NeoTreeFloatBorder guifg=#7D4B67 guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeWinSeparator guifg=#EFF2F1 guibg=NONE gui=NONE cterm=NONE

  " NeoTree with transparent background
  hi NeoTreeNormal guibg=NONE guifg=#F159BC gui=NONE cterm=NONE
  hi NeoTreeEndOfBuffer guibg=NONE guifg=#F159BC gui=NONE cterm=NONE
  hi NeoTreeRootName guifg=#522940 guibg=NONE gui=bold cterm=bold

  " TabLine highlighting with complementary accents
  hi TabLine guifg=#F159BC guibg=#EFF2F1 gui=NONE cterm=NONE
  hi TabLineFill guifg=NONE guibg=NONE gui=NONE cterm=NONE
  hi TabLineSel guifg=#0D100E guibg=#522940 gui=bold cterm=bold
  hi TabLineSeparator guifg=#6D4B7D guibg=#EFF2F1 gui=NONE cterm=NONE

  " Interactive elements with complementary contrast
  hi Search guifg=#0D100E guibg=#6B3A55 gui=NONE cterm=NONE
  hi Visual guifg=#0D100E guibg=#6D4B7D gui=NONE cterm=NONE
  hi MatchParen guifg=#0D100E guibg=#522940 gui=bold cterm=bold

  " Menu item hover highlight
  hi CmpItemAbbrMatch guifg=#522940 guibg=NONE gui=bold cterm=bold
  hi CmpItemAbbrMatchFuzzy guifg=#6B3A55 guibg=NONE gui=bold cterm=bold
  hi CmpItemMenu guifg=#E41A8B guibg=NONE gui=italic cterm=italic
  hi CmpItemAbbr guifg=#F159BC guibg=NONE gui=NONE cterm=NONE
  hi CmpItemAbbrDeprecated guifg=#622D7C guibg=NONE gui=strikethrough cterm=strikethrough

  " Specific menu highlight groups
  hi WhichKey guifg=#522940 guibg=NONE gui=NONE cterm=NONE
  hi WhichKeySeparator guifg=#622D7C guibg=NONE gui=NONE cterm=NONE
  hi WhichKeyGroup guifg=#7D4B67 guibg=NONE gui=NONE cterm=NONE
  hi WhichKeyDesc guifg=#6B3A55 guibg=NONE gui=NONE cterm=NONE
  hi WhichKeyFloat guibg=#EFF2F1 guifg=NONE gui=NONE cterm=NONE

  " Selection and hover highlights with inverted colors
  hi CursorColumn guifg=NONE guibg=#FFFFFF gui=NONE cterm=NONE
  hi Cursor guibg=#F159BC guifg=#0D100E gui=NONE cterm=NONE
  hi lCursor guibg=#0D100E guifg=#F159BC gui=NONE cterm=NONE
  hi CursorIM guibg=#0D100E guifg=#F159BC gui=NONE cterm=NONE
  hi TermCursor guibg=#F159BC guifg=#0D100E gui=NONE cterm=NONE
  hi TermCursorNC guibg=#EFF2F1 guifg=#F159BC gui=NONE cterm=NONE
  hi CursorLine guibg=NONE ctermbg=NONE gui=underline cterm=underline
  hi CursorLineNr guifg=#522940 guibg=NONE gui=bold cterm=bold

  hi QuickFixLine guifg=#0D100E guibg=#6B3A55 gui=NONE cterm=NONE
  hi IncSearch guifg=#0D100E guibg=#522940 gui=NONE cterm=NONE
  hi NormalNC guibg=#0D100E guifg=#E41A8B gui=NONE cterm=NONE
  hi Directory guifg=#522940 guibg=NONE gui=NONE cterm=NONE
  hi WildMenu guifg=#0D100E guibg=#522940 gui=bold cterm=bold

  " Add highlight groups for focused items with inverted colors
  hi CursorLineFold guifg=#522940 guibg=#0D100E gui=NONE cterm=NONE
  hi FoldColumn guifg=#E41A8B guibg=NONE gui=NONE cterm=NONE
  hi Folded guifg=#F159BC guibg=#FFFFFF gui=italic cterm=italic

  " File explorer specific highlights
  hi NeoTreeNormal guibg=NONE guifg=#F159BC gui=NONE cterm=NONE
  hi NeoTreeEndOfBuffer guibg=NONE guifg=#F159BC gui=NONE cterm=NONE
  hi NeoTreeRootName guifg=#522940 guibg=NONE gui=bold cterm=bold
  hi NeoTreeFileName guifg=#F159BC guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeFileIcon guifg=#6B3A55 guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeDirectoryName guifg=#6B3A55 guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeDirectoryIcon guifg=#6B3A55 guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeGitModified guifg=#7D4B67 guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeGitAdded guifg=#7C578F guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeGitDeleted guifg=#656AA3 guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeGitUntracked guifg=#AA7AC2 guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeIndentMarker guifg=#8F5776 guibg=NONE gui=NONE cterm=NONE
  hi NeoTreeSymbolicLinkTarget guifg=#7D4B67 guibg=NONE gui=NONE cterm=NONE

  " File explorer cursor highlights with strong contrast
  " hi NeoTreeCursorLine guibg=#6B3A55 guifg=#0D100E gui=bold cterm=bold
  " hi! link NeoTreeCursor NeoTreeCursorLine
  " hi! link NeoTreeCursorLineSign NeoTreeCursorLine

  " Use wallbash colors for explorer snack in light mode
  hi WinBar guifg=#F159BC guibg=#FFFFFF gui=bold cterm=bold
  hi WinBarNC guifg=#E41A8B guibg=#EFF2F1 gui=NONE cterm=NONE
  hi ExplorerSnack guibg=#522940 guifg=#0D100E gui=bold cterm=bold
  hi BufferTabpageFill guibg=#0D100E guifg=#622D7C gui=NONE cterm=NONE
  hi BufferCurrent guifg=#0D100E guibg=#522940 gui=bold cterm=bold
  hi BufferCurrentMod guifg=#0D100E guibg=#7D4B67 gui=bold cterm=bold
  hi BufferCurrentSign guifg=#522940 guibg=#EFF2F1 gui=NONE cterm=NONE
  hi BufferVisible guifg=#F159BC guibg=#FFFFFF gui=NONE cterm=NONE
  hi BufferVisibleMod guifg=#E41A8B guibg=#FFFFFF gui=NONE cterm=NONE
  hi BufferVisibleSign guifg=#7D4B67 guibg=#EFF2F1 gui=NONE cterm=NONE
  hi BufferInactive guifg=#622D7C guibg=#EFF2F1 gui=NONE cterm=NONE
  hi BufferInactiveMod guifg=#A36588 guibg=#EFF2F1 gui=NONE cterm=NONE
  hi BufferInactiveSign guifg=#A36588 guibg=#EFF2F1 gui=NONE cterm=NONE

  " Fix link colors to make them more visible
  hi link Hyperlink NONE
  hi link markdownLinkText NONE
  hi Underlined guifg=#FF00FF guibg=NONE gui=bold,underline cterm=bold,underline
  hi Special guifg=#FF00FF guibg=NONE gui=bold cterm=bold
  hi markdownUrl guifg=#FF00FF guibg=NONE gui=underline cterm=underline
  hi markdownLinkText guifg=#FF00FF guibg=NONE gui=bold cterm=bold
  hi htmlLink guifg=#FF00FF guibg=NONE gui=bold,underline cterm=bold,underline

  " Add more direct highlights for badges in markdown
  hi markdownH1 guifg=#FF00FF guibg=NONE gui=bold cterm=bold
  hi markdownLinkDelimiter guifg=#FF00FF guibg=NONE gui=bold cterm=bold
  hi markdownLinkTextDelimiter guifg=#FF00FF guibg=NONE gui=bold cterm=bold
  hi markdownIdDeclaration guifg=#FF00FF guibg=NONE gui=bold cterm=bold
endif

" UI elements that are the same in both themes with transparent backgrounds
hi NormalFloat guibg=NONE guifg=NONE gui=NONE cterm=NONE
hi FloatBorder guifg=#6D4B7D guibg=NONE gui=NONE cterm=NONE
hi SignColumn guifg=NONE guibg=NONE gui=NONE cterm=NONE
hi DiffAdd guifg=#0D100E guibg=#C27AA9 gui=NONE cterm=NONE
hi DiffChange guifg=#0D100E guibg=#8F65A3 gui=NONE cterm=NONE
hi DiffDelete guifg=#0D100E guibg=#656AA3 gui=NONE cterm=NONE
hi TabLineFill guifg=NONE guibg=NONE gui=NONE cterm=NONE

" Fix selection highlighting with proper color derivatives
hi TelescopeSelection guibg=#EECCFF guifg=#F159BC gui=bold cterm=bold
hi TelescopeSelectionCaret guifg=#0D100E guibg=#EECCFF gui=bold cterm=bold
hi TelescopeMultiSelection guibg=#CD9AE6 guifg=#F159BC gui=bold cterm=bold
hi TelescopeMatching guifg=#7A80C2 guibg=NONE gui=bold cterm=bold

" Minimal fix for explorer selection highlighting
hi NeoTreeCursorLine guibg=#EECCFF guifg=#F159BC gui=bold

" Fix for LazyVim menu selection highlighting
hi Visual guibg=#CCD0FF guifg=#F159BC gui=bold
hi CursorLine guibg=NONE ctermbg=NONE gui=underline cterm=underline
hi PmenuSel guibg=#CCD0FF guifg=#F159BC gui=bold
hi WildMenu guibg=#CCD0FF guifg=#F159BC gui=bold

" Create improved autocommands to ensure highlighting persists with NeoTree focus fixes
augroup WallbashSelectionFix
  autocmd!
  " Force these persistent highlights with transparent backgrounds where possible
  autocmd ColorScheme * if &background == 'dark' |
    \ hi Normal guibg=NONE |
    \ hi NeoTreeNormal guibg=NONE |
    \ hi SignColumn guibg=NONE |
    \ hi NormalFloat guibg=NONE |
    \ hi FloatBorder guibg=NONE |
    \ hi TabLineFill guibg=NONE |
    \ else |
    \ hi Normal guibg=NONE |
    \ hi NeoTreeNormal guibg=NONE |
    \ hi SignColumn guibg=NONE |
    \ hi NormalFloat guibg=NONE |
    \ hi FloatBorder guibg=NONE |
    \ hi TabLineFill guibg=NONE |
    \ endif

  " Force NeoTree background to be transparent even when unfocused
  autocmd WinEnter,WinLeave,BufEnter,BufLeave * if &ft == 'neo-tree' || &ft == 'NvimTree' |
    \ hi NeoTreeNormal guibg=NONE |
    \ hi NeoTreeEndOfBuffer guibg=NONE |
    \ endif

  " Fix NeoTree unfocus issue specifically in LazyVim
  autocmd VimEnter,ColorScheme * hi link NeoTreeNormalNC NeoTreeNormal

  " Make CursorLine less obtrusive by using underline instead of background
  autocmd ColorScheme * hi CursorLine guibg=NONE ctermbg=NONE gui=underline cterm=underline

  " Make links visible across modes
  autocmd ColorScheme * if &background == 'dark' |
    \ hi Underlined guifg=#FF00FF guibg=NONE gui=bold,underline cterm=bold,underline |
    \ hi Special guifg=#FF00FF guibg=NONE gui=bold cterm=bold |
    \ else |
    \ hi Underlined guifg=#FF00FF guibg=NONE gui=bold,underline cterm=bold,underline |
    \ hi Special guifg=#FF00FF guibg=NONE gui=bold cterm=bold |
    \ endif

  " Fix markdown links specifically
  autocmd FileType markdown hi markdownUrl guifg=#FF00FF guibg=NONE gui=underline,bold
  autocmd FileType markdown hi markdownLinkText guifg=#FF00FF guibg=NONE gui=bold
  autocmd FileType markdown hi markdownIdDeclaration guifg=#FF00FF guibg=NONE gui=bold
  autocmd FileType markdown hi htmlLink guifg=#FF00FF guibg=NONE gui=bold,underline
augroup END

" Create a more aggressive fix for NeoTree background in LazyVim
augroup FixNeoTreeBackground
  autocmd!
  " Force NONE background for NeoTree at various points to override tokyonight fallback
  autocmd ColorScheme,VimEnter,WinEnter,BufEnter * hi NeoTreeNormal guibg=NONE guifg=#0D100E ctermbg=NONE
  autocmd ColorScheme,VimEnter,WinEnter,BufEnter * hi NeoTreeNormalNC guibg=NONE guifg=#EFF2F1 ctermbg=NONE
  autocmd ColorScheme,VimEnter,WinEnter,BufEnter * hi NeoTreeEndOfBuffer guibg=NONE guifg=#0D100E ctermbg=NONE

  " Also fix NvimTree for NvChad
  autocmd ColorScheme,VimEnter,WinEnter,BufEnter * hi NvimTreeNormal guibg=NONE guifg=#0D100E ctermbg=NONE
  autocmd ColorScheme,VimEnter,WinEnter,BufEnter * hi NvimTreeNormalNC guibg=NONE guifg=#EFF2F1 ctermbg=NONE
  autocmd ColorScheme,VimEnter,WinEnter,BufEnter * hi NvimTreeEndOfBuffer guibg=NONE guifg=#0D100E ctermbg=NONE

  " Apply highlight based on current theme
  autocmd ColorScheme,VimEnter * if &background == 'dark' |
    \ hi NeoTreeCursorLine guibg=#EECCFF guifg=#F159BC gui=bold cterm=bold |
    \ hi NvimTreeCursorLine guibg=#EECCFF guifg=#F159BC gui=bold cterm=bold |
    \ else |
    \ hi NeoTreeCursorLine guibg=#522940 guifg=#0D100E gui=bold cterm=bold |
    \ hi NvimTreeCursorLine guibg=#522940 guifg=#0D100E gui=bold cterm=bold |
    \ endif

  " Force execution after other plugins have loaded
  autocmd VimEnter * doautocmd ColorScheme
augroup END

" Add custom autocommand specifically for LazyVim markdown links
augroup LazyVimMarkdownFix
  autocmd!
  " Force link visibility in LazyVim with stronger override
  autocmd FileType markdown,markdown.mdx,markdown.gfm hi! def link markdownUrl MagentaLink
  autocmd FileType markdown,markdown.mdx,markdown.gfm hi! def link markdownLinkText MagentaLink
  autocmd FileType markdown,markdown.mdx,markdown.gfm hi! def link markdownLink MagentaLink
  autocmd FileType markdown,markdown.mdx,markdown.gfm hi! def link markdownLinkDelimiter MagentaLink
  autocmd FileType markdown,markdown.mdx,markdown.gfm hi! MagentaLink guifg=#FF00FF gui=bold,underline

  " Apply when LazyVim is detected
  autocmd User LazyVimStarted doautocmd FileType markdown
  autocmd VimEnter * if exists('g:loaded_lazy') | doautocmd FileType markdown | endif
augroup END

" Add custom autocommand specifically for markdown files with links
augroup MarkdownLinkFix
  autocmd!
  " Use bright hardcoded magenta that will definitely be visible
  autocmd FileType markdown hi markdownUrl guifg=#FF00FF guibg=NONE gui=underline,bold
  autocmd FileType markdown hi markdownLinkText guifg=#FF00FF guibg=NONE gui=bold
  autocmd FileType markdown hi markdownIdDeclaration guifg=#FF00FF guibg=NONE gui=bold
  autocmd FileType markdown hi htmlLink guifg=#FF00FF guibg=NONE gui=bold,underline

  " Force these highlights right after vim loads
  autocmd VimEnter * if &ft == 'markdown' | doautocmd FileType markdown | endif
augroup END

" Remove possibly conflicting previous autocommands
augroup LazyVimFix
  autocmd!
augroup END

augroup MinimalExplorerFix
  autocmd!
augroup END
