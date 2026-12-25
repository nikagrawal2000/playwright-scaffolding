import { expect, test } from '../../../fixtures/pom/test-options';

test.describe('forbidden: no-hardcoded-test-content', () => {
    test('no-hardcoded-test-content', { tag: '@smoke' }, async ({ page }) => {
        await expect(page.getByRole('heading')).toHaveText('Login');
        await expect(page).toHaveURL(/./);
    });
});
