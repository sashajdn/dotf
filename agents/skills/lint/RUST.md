# Rust linting

## Define magic variables.
```rust
// Bad
let task_a = Task::new("consolidator");
let task_b = Task::new("consolidator");

// Good
const TASK_NAME: &str = "consolidator"
// ..
let task_a = Task::new(TASK_NAME);
let task_b = Task::new(TASK_NAME);

// Better if forms exclusive set of possible tasks.
enum TaskType {
    Consolidator,
    Other,
}

impl fmt::Display for TaskType { .. }
```

## Reuse application code surface as much as possible in tests
```rust

// bad
#[test]
fn some_test() {

    // Use some adhoc insert.
    sqlx::query(
            "insert into deposit (source, status, quantity, symbol, symbol_id, user_id)
            values ('INTERNAL', 'CONFIRMED', 2, 'JTO', $1, 10)",
}

// good
#[test]
fn some_test_better_test() {
    // Use well defined abstraction that exercises application code.
    // This is preferred as the test won't break under a schema change.
    let deposit = Deposit::new();
    Store.insert_deposit(deposit)
}
```
