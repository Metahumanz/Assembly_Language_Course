/* CALENDAR_C.c - Monthly calendar in C; compile with GCC -O0 -g. */
#include <stdio.h>

static const char *const month_names[12] = {
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December"
};
static const int month_lengths[12] = {
    31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31
};
static const int days_before_month[12] = {
    0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334
};

static int is_leap(int year)
{
    return year % 400 == 0 || (year % 4 == 0 && year % 100 != 0);
}

/* 0=Sunday, 1=Monday, ..., 6=Saturday. */
static int first_weekday(int year, int month)
{
    int y = year - 1;
    int count = year + y / 4 - y / 100 + y / 400
              + days_before_month[month - 1];
    if (month > 2 && is_leap(year)) {
        ++count;
    }
    return count % 7;
}

static void print_calendar(int year, int month)
{
    int days = month_lengths[month - 1];
    int column = first_weekday(year, month);
    if (month == 2 && is_leap(year)) {
        ++days;
    }

    printf("\n%d  %s\n", year, month_names[month - 1]);
    puts("Su Mo Tu We Th Fr Sa");

    for (int i = 0; i < column; ++i) {
        printf("   ");
    }
    for (int day = 1; day <= days; ++day) {
        printf("%2d ", day);
        if (++column == 7) {
            putchar('\n');
            column = 0;
        }
    }
    if (column != 0) {
        putchar('\n');
    }
    putchar('\n');
}

int main(void)
{
    int year, month;

    do {
        printf("Please input year (1900-2099): ");
        if (scanf("%d", &year) != 1) return 1;
        if (year < 1900 || year > 2099) puts("Invalid year, please try again.");
    } while (year < 1900 || year > 2099);

    do {
        printf("Please input month (1-12): ");
        if (scanf("%d", &month) != 1) return 1;
        if (month < 1 || month > 12) puts("Invalid month, please try again.");
    } while (month < 1 || month > 12);

    print_calendar(year, month);
    return 0;
}
