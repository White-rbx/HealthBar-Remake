do
    local mathUI=loc.API.NativeMath
    local inputs={
        [=[\aleph_0]=], [=[\mathbb{R}\setminus\mathbb{Q}]=],
        [=[\frac{\widehat{x}+\bar{y}}{\sqrt{z}}]=], [=[\underbrace{a+b+c}_{\text{Total}}]=],
        [=[\begin{pmatrix}a & b\\ c & d\end{pmatrix}]=],
        [=[f(x)=\begin{cases}x^2 & x\geq0\\ -x & x<0\end{cases}]=],
        [=[\begin{aligned}\oint_{\partial\Omega}\left(\sum_{n=1}^{\infty}\frac{x^n}{n!}\right)dx &=\int_0^\infty\zeta(s)e^{-s\aleph_0}\,ds\\ &\quad+\lim_{x\to0^+}x^x\end{aligned}]=],
        [=[\overbrace{\overset{A}{\binom{n}{k}}}^{\ell}\not\equiv\boxed{\cancel{\mathcal{F}}}]=],
        [=[\mathbb{N}\supseteq\mathbb{Z}\parallel\mathfrak{R}\ddot{z}\overrightarrow{AB}\widetilde{cd}]=],
        [=[\begin{Vmatrix}1&2\\3&4\end{Vmatrix}]=],
    }
    for i,source in ipairs(inputs) do
        local ast=mathUI.parse(source)
        local box=ast and mathUI.measure({ast=ast,source=source,display=true},18,Enum.Font.SourceSans)
        verify("advanced math fixture "..i,box and box.w>0 and #box.paint>0)
    end
    local ast,issue=mathUI.parse([=[a+\unknown{x}]=])
    verify("unsupported command reports confirmed byte without dropping source",not ast and issue.command=="unknown" and issue.byte==3)
    local source=[=[$\unknown{x}$ beside $\aleph_0$]=]
    local parts,hasMath=mathUI.prepare({{kind="text",text=source}},false)
    verify("malformed expression falls back independently of valid neighboring math",hasMath and mathUI.fallbackText(parts)==source)
    local _,bad=mathUI.parse([=[\begin{pmatrix}a&b\\c\end{pmatrix}]=])
    verify("matrix shape errors are identified",bad.code=="MATH_MATRIX_DIMENSIONS")
end
