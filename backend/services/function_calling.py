"""
EdgeClass AI — Function Calling Layer
Tools: Calculator, Python Code Executor (sandboxed), Quiz Generator stub.
"""
import ast
import math
import operator
import logging
import signal
import threading
from typing import Any, Optional

logger = logging.getLogger(__name__)

# ── Safe Math Evaluator ────────────────────────────────────────────────────────

SAFE_OPERATORS = {
    ast.Add: operator.add,
    ast.Sub: operator.sub,
    ast.Mult: operator.mul,
    ast.Div: operator.truediv,
    ast.Pow: operator.pow,
    ast.USub: operator.neg,
    ast.Mod: operator.mod,
    ast.FloorDiv: operator.floordiv,
}

SAFE_FUNCTIONS = {
    "sqrt": math.sqrt,
    "sin": math.sin,
    "cos": math.cos,
    "tan": math.tan,
    "log": math.log,
    "log10": math.log10,
    "abs": abs,
    "round": round,
    "pi": math.pi,
    "e": math.e,
    "factorial": math.factorial,
}


def _eval_node(node: ast.expr) -> Any:
    if isinstance(node, ast.Constant):
        if isinstance(node.value, (int, float)):
            return node.value
        raise ValueError(f"Unsafe constant: {node.value}")
    elif isinstance(node, ast.BinOp):
        op = SAFE_OPERATORS.get(type(node.op))
        if op is None:
            raise ValueError(f"Unsupported operator: {type(node.op).__name__}")
        return op(_eval_node(node.left), _eval_node(node.right))
    elif isinstance(node, ast.UnaryOp):
        op = SAFE_OPERATORS.get(type(node.op))
        if op is None:
            raise ValueError(f"Unsupported unary op: {type(node.op).__name__}")
        return op(_eval_node(node.operand))
    elif isinstance(node, ast.Call):
        func_name = node.func.id if isinstance(node.func, ast.Name) else None
        if func_name not in SAFE_FUNCTIONS:
            raise ValueError(f"Unsafe function call: {func_name}")
        args = [_eval_node(a) for a in node.args]
        return SAFE_FUNCTIONS[func_name](*args)
    elif isinstance(node, ast.Name):
        if node.id in SAFE_FUNCTIONS:
            v = SAFE_FUNCTIONS[node.id]
            if isinstance(v, (int, float)):   # constants like pi, e
                return v
        raise ValueError(f"Unsafe name: {node.id}")
    raise ValueError(f"Unsupported AST node: {type(node).__name__}")


def calculator(expression: str) -> dict:
    """
    Safely evaluate a mathematical expression.
    Returns {"result": value, "expression": expr} or {"error": msg}.
    """
    try:
        expression = expression.strip()
        tree = ast.parse(expression, mode="eval")
        result = _eval_node(tree.body)
        return {"result": result, "expression": expression}
    except Exception as e:
        logger.warning(f"Calculator error: {e}")
        return {"error": str(e), "expression": expression}


# ── Safe Python Code Executor ─────────────────────────────────────────────────

BLOCKED_KEYWORDS = [
    "import", "__import__", "exec", "eval", "open", "os", "sys",
    "subprocess", "socket", "pathlib", "shutil", "pickle",
    "__builtins__", "globals", "locals", "vars", "dir",
    "getattr", "setattr", "delattr", "compile",
]

TIMEOUT_SECONDS = 5


def run_code(code: str) -> dict:
    """
    Execute Python code in a restricted namespace with a timeout.
    Returns {"output": str, "error": str|None}.
    """
    # Basic static analysis — block dangerous patterns
    for kw in BLOCKED_KEYWORDS:
        if kw in code:
            return {"output": "", "error": f"Blocked keyword: '{kw}'"}

    output_lines = []
    error_msg = None

    def _execute():
        nonlocal error_msg
        safe_globals = {
            "__builtins__": {
                "print": lambda *a, **k: output_lines.append(" ".join(str(x) for x in a)),
                "range": range,
                "len": len,
                "int": int,
                "float": float,
                "str": str,
                "list": list,
                "dict": dict,
                "sum": sum,
                "max": max,
                "min": min,
                "abs": abs,
                "round": round,
                "sorted": sorted,
                "enumerate": enumerate,
                "zip": zip,
                "map": map,
                "filter": filter,
                "True": True,
                "False": False,
                "None": None,
            }
        }
        try:
            exec(compile(code, "<sandbox>", "exec"), safe_globals)
        except Exception as e:
            error_msg = str(e)

    thread = threading.Thread(target=_execute, daemon=True)
    thread.start()
    thread.join(TIMEOUT_SECONDS)

    if thread.is_alive():
        return {"output": "", "error": f"Execution timed out after {TIMEOUT_SECONDS}s"}

    return {
        "output": "\n".join(output_lines),
        "error": error_msg,
    }


# ── Tool Registry ─────────────────────────────────────────────────────────────

TOOL_SCHEMAS = [
    {
        "name": "calculator",
        "description": "Evaluate a mathematical expression. Use for arithmetic, algebra, trigonometry.",
        "parameters": {
            "type": "object",
            "properties": {
                "expression": {
                    "type": "string",
                    "description": "Math expression, e.g. '2 + 2', 'sqrt(144)', 'sin(pi/2)'",
                },
            },
            "required": ["expression"],
        },
    },
    {
        "name": "run_code",
        "description": "Execute Python code and return output. Use for demonstrations and algorithms.",
        "parameters": {
            "type": "object",
            "properties": {
                "code": {
                    "type": "string",
                    "description": "Python code to run in a safe sandbox.",
                },
            },
            "required": ["code"],
        },
    },
]


def dispatch_tool(tool_name: str, args: dict) -> Optional[str]:
    """Dispatch a tool call and return the result as a string."""
    if tool_name == "calculator":
        result = calculator(args.get("expression", ""))
        if "error" in result:
            return f"Calculator error: {result['error']}"
        return f"= {result['result']}"
    elif tool_name == "run_code":
        result = run_code(args.get("code", ""))
        out = result.get("output", "")
        err = result.get("error")
        if err:
            return f"Output:\n{out}\nError: {err}"
        return f"Output:\n{out}" if out else "(No output)"
    return None
