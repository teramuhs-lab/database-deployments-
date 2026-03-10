# Naming Conventions

Consistent naming makes scripts predictable, sortable, and automatable. The pipeline lint stage enforces these rules.

## Migration Files

**Pattern:** `V###__description.sql`

```
V001__create_customers_table.sql
│ │    │                       │
│ │    │                       └── Always .sql extension
│ │    └── Short description in lowercase_with_underscores
│ └── Three-digit version number (001, 002, 003...)
└── "V" prefix = Version (forward migration)
```

**The double underscore (`__`) is required.** It separates the version from the description. This is a common convention used by tools like Flyway — learning it now will help you later.

### Examples

```
V001__create_customers_table.sql          ✅ Good
V002__add_email_index_to_customers.sql    ✅ Good
V003__insert_default_lookup_values.sql    ✅ Good
V010__alter_orders_add_status_column.sql  ✅ Good

create_customers.sql                      ❌ Missing V### prefix
V1__create_customers.sql                  ❌ Version must be 3 digits
V001_create_customers.sql                 ❌ Single underscore (need double)
V001__Create_Customers_Table.sql          ❌ Description must be lowercase
V001__create customers table.sql          ❌ No spaces (use underscores)
```

## Rollback Files

**Pattern:** `R###__description.sql`

The version number must match the migration it reverses.

```
Migration:  V001__create_customers_table.sql
Rollback:   R001__drop_customers_table.sql
             │
             └── "R" prefix = Rollback
```

### Examples

```
R001__drop_customers_table.sql            ✅ Matches V001
R002__remove_email_index.sql              ✅ Matches V002
R003__delete_default_lookup_values.sql    ✅ Matches V003
```

## Version Numbering Rules

1. **Sequential**: 001, 002, 003... (never skip numbers)
2. **Never reuse**: If V005 was deployed and rolled back, the next migration is V006
3. **Three digits**: Gives you 999 versions before needing a new format
4. **One change per version**: Don't pack multiple changes into one migration

### Why Never Reuse?

Imagine V005 was deployed to Dev, then rolled back. If you create a new V005 with different SQL:
- Dev already ran V005 (the old one) — it won't run the new one
- Test never saw V005 — it runs the new one
- Now Dev and Test have different schemas. This is called **environment drift** and it's one of the hardest bugs to diagnose.

## SQL Object Naming (Inside Scripts)

These aren't enforced by the pipeline, but following them will make your scripts consistent:

| Object | Convention | Example |
|---|---|---|
| Tables | PascalCase, singular | `Customers`, `OrderDetail` |
| Columns | PascalCase | `FirstName`, `CreatedDate` |
| Primary Keys | `PK_TableName` | `PK_Customers` |
| Foreign Keys | `FK_Child_Parent` | `FK_Orders_Customers` |
| Indexes | `IX_TableName_Columns` | `IX_Customers_Email` |
| Default Constraints | `DF_Table_Column` | `DF_Customers_IsActive` |

## File Descriptions — What to Write

The description should say **what the migration does**, not **why**.

```
V004__add_email_index_to_customers.sql    ✅ What: adds an index
V004__improve_customer_search.sql         ❌ Why: business reason (not specific enough)
V004__fix_bug_1234.sql                    ❌ Not descriptive of the change
```
