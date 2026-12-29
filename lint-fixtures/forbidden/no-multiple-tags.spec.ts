import { expect, test } from '../../../fixtures/pom/test-options';

test.describe('forbidden: no-multiple-tags', () => {
    test(
        'no-multiple-tags',
        { tag: ['@smoke', '@regression'] },
        async ({ page }) => {
            await expect(page).toHaveURL(/./);
        }
    );
});
