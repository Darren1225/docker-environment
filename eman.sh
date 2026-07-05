#!/bin/bash

# ==============================================================================
# Environment Manager (eman)
# ==============================================================================

WORKSPACE_ROOT="$HOME/workspace"
TUTORIAL_DIR="$WORKSPACE_ROOT/lab-0-tutorial"

show_menu() {
    echo "AISLab Environment Validator"
    echo "----------------------------------------"
    echo "Usage: eman <target>"
    echo ""
    echo "Targets:"
    echo "  check-verilator         Show Verilator version"
    echo "  c-compiler-version      Show GCC/G++ and Make versions"
    echo "  verilator-example       Compile & run Verilog simulation"
    echo "  c-compiler-example      Compile & run C++ array test"
    echo "----------------------------------------"
}

case "$1" in
    check-verilator)
        if command -v verilator >/dev/null 2>&1; then
            echo "[OK] $(verilator --version)"
        else
            echo "[Fail] Verilator is missing from PATH."
        fi
        ;;
        
    c-compiler-version)
        echo "[GCC]  $(gcc --version | head -1)"
        echo "[G++]  $(g++ --version | head -1)"
        echo "[Make] $(make --version | head -1)"
        ;;
        
    verilator-example)
        if [ -d "$TUTORIAL_DIR/verilog" ]; then
            echo ">> Starting Verilator testsuite..."
            cd "$TUTORIAL_DIR/verilog"
            make clean && make && make run
        else
            echo "[Fail] Directory missing. Did you mount lab-0-tutorial?"
        fi
        ;;
        
    c-compiler-example)
        if [ -d "$TUTORIAL_DIR/c_cpp" ]; then
            echo ">> Starting C++ Compiler testsuite..."
            cd "$TUTORIAL_DIR/c_cpp"
            make clean && make && make run
        else
            echo "[Fail] Directory missing. Did you mount lab-0-tutorial?"
        fi
        ;;
        
    *)
        show_menu
        ;;
esac