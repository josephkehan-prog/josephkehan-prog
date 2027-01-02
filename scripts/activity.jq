# Renders the activity card as an animated SVG.
# Input: the GraphQL response from .github/workflows/activity.yml. Argument: $theme (dark|light).
def esc: gsub("&";"&amp;") | gsub("<";"&lt;") | gsub(">";"&gt;");
def plural($n; $word): if $n == 1 then $word else $word + "s" end;

(if $theme == "dark"
 then {fg:"#f0f6fc", muted:"#9198a1", levels:["#151b23","#12355f","#1f5fae","#4493f8","#a5d0ff"]}
 else {fg:"#1f2328", muted:"#59636e", levels:["#eff2f5","#b6dcff","#54aeff","#0969da","#0a3069"]} end) as $c
| {NONE:0, FIRST_QUARTILE:1, SECOND_QUARTILE:2, THIRD_QUARTILE:3, FOURTH_QUARTILE:4} as $level
| .data as $d
| ($d.user.contributionsCollection.contributionCalendar.weeks[-40:]) as $weeks
| ([$weeks[].contributionDays[].contributionCount] | add) as $total
| $d.search.issueCount as $merged
| ([$d.search.nodes[].repository] | unique_by(.nameWithOwner)) as $repos
| ([$repos[].primaryLanguage.name | values] | group_by(.) | sort_by(-length) | map(.[0]) | .[:5] | join(" · ")) as $langs
| [ {n:$merged, l:"merged \(plural($merged; "PR")) to other projects"},
    {n:($repos|length), l:"open-source \(plural($repos|length; "project")) helped"},
    {n:$total, l:"public \(plural($total; "contribution")), last 40 weeks"} ] as $stats
| "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 880 318\" role=\"img\" aria-labelledby=\"t\" font-family=\"-apple-system, BlinkMacSystemFont, 'Segoe UI', Helvetica, Arial, sans-serif\">
<title id=\"t\">\($stats | map("\(.n) \(.l)") | join("; ") | esc)</title>
<style>
.n{fill:\($c.fg);font-size:46px;font-weight:700;letter-spacing:-1px}
.l{fill:\($c.muted);font-size:17px}
.s{animation:rise .7s cubic-bezier(.2,.8,.2,1) both}
.w{animation:rise .5s cubic-bezier(.2,.8,.2,1) both}
.on{animation:wave 8s ease-in-out infinite}
@keyframes rise{from{opacity:0;transform:translateY(10px)}}
@keyframes wave{0%,12%,100%{opacity:1}6%{opacity:.35}}
@media (prefers-reduced-motion:reduce){*{animation:none!important}}
</style>",
  ($stats | to_entries[] | "<g class=\"s\" style=\"animation-delay:\(.key*150)ms\"><text class=\"n\" x=\"\(4 + .key*296)\" y=\"48\">\(.value.n)</text><text class=\"l\" x=\"\(4 + .key*296)\" y=\"76\">\(.value.l|esc)</text></g>"),
  ($weeks | to_entries[] | .key as $x
    | "<g class=\"w\" style=\"animation-delay:\(400 + $x*25)ms\">"
      + ([.value.contributionDays[] | $level[.contributionLevel] as $v
          | "<rect x=\"\($x*22 + 2)\" y=\"\(.weekday*22 + 108)\" width=\"18\" height=\"18\" rx=\"4\" fill=\"\($c.levels[$v])\""
            + (if $v > 0 then " class=\"on\" style=\"animation-delay:\(3000 + $x*60)ms\"" else "" end) + "/>"] | join(""))
      + "</g>"),
  "<text class=\"l\" x=\"4\" y=\"296\">Contributed to projects in \($langs|esc)</text>",
  "</svg>"
