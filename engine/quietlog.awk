# drops the "no graphics card" messages of a run without a window, keeps every other error
/^ERROR: .*Multimesh/ {skip=1; next}
skip && /^[ \t]/ {next}
{skip=0; print; fflush()}
