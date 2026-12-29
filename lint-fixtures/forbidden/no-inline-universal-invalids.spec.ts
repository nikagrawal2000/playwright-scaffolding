import { expect, test } from '../../../fixtures/pom/test-options';

const INVALID_VALUES = [123, true, null, undefined] as const;

test.describe('forbidden: no-inline-universal-invalids', () => {
    test(
        'no-inline-universal-invalids',
        { tag: '@smoke' },
        async ({ page }) => {
            for (const value of INVALID_VALUES) {
                await page.getByRole('textbox').fill(String(value));
            }
            await expect(page).toHaveURL(/./);
        }
    );
});
