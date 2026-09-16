<?php
/* Smarty version 3.1.29, created on 2018-12-23 12:18:00
  from "/home/mhd-01/www.enricod.it/htdocs/templates/galleries.tpl" */

if ($_smarty_tpl->smarty->ext->_validateCompiled->decodeProperties($_smarty_tpl, array (
  'has_nocache_code' => false,
  'version' => '3.1.29',
  'unifunc' => 'content_5c1f6ee8892c24_15446581',
  'file_dependency' => 
  array (
    'ae79684ed6f47b83e71f09e40e8845c0a1d97548' => 
    array (
      0 => '/home/mhd-01/www.enricod.it/htdocs/templates/galleries.tpl',
      1 => 1545560170,
      2 => 'file',
    ),
  ),
  'includes' => 
  array (
    'file:header.tpl' => 1,
    'file:footer.tpl' => 1,
  ),
),false)) {
function content_5c1f6ee8892c24_15446581 ($_smarty_tpl) {
$_smarty_tpl->smarty->ext->configLoad->_loadConfigFile($_smarty_tpl, "test.conf", "setup", 0);
?>

<?php $_smarty_tpl->smarty->ext->_subtemplate->render($_smarty_tpl, "file:header.tpl", $_smarty_tpl->cache_id, $_smarty_tpl->compile_id, 0, $_smarty_tpl->cache_lifetime, array('title'=>"Enrico Donelli Photography",'page'=>"galleries"), 0, false);
?>


<div class="container">
    <header >
        <h1>Galleries</h1>
    </header>
    
    <div class="row">
        <?php
$_from = $_smarty_tpl->tpl_vars['galleries']->value;
if (!is_array($_from) && !is_object($_from)) {
settype($_from, 'array');
}
$__foreach_g_0_saved_item = isset($_smarty_tpl->tpl_vars['g']) ? $_smarty_tpl->tpl_vars['g'] : false;
$_smarty_tpl->tpl_vars['g'] = new Smarty_Variable();
$_smarty_tpl->tpl_vars['g']->_loop = false;
foreach ($_from as $_smarty_tpl->tpl_vars['g']->value) {
$_smarty_tpl->tpl_vars['g']->_loop = true;
$__foreach_g_0_saved_local_item = $_smarty_tpl->tpl_vars['g'];
?>
        <div class="col-md-4"><a href="./gallery.php?g=<?php echo $_smarty_tpl->tpl_vars['g']->value->dirname;?>
" ><img
                    src="photographs/galleries/<?php echo $_smarty_tpl->tpl_vars['g']->value->dirname;?>
/thumbs/<?php echo $_smarty_tpl->tpl_vars['g']->value->coverImage;?>
"
                    alt="<?php echo $_smarty_tpl->tpl_vars['g']->value->dirname;?>
"></a> <br /><?php echo $_smarty_tpl->tpl_vars['g']->value->nome;?>
</div>
        <?php
$_smarty_tpl->tpl_vars['g'] = $__foreach_g_0_saved_local_item;
}
if ($__foreach_g_0_saved_item) {
$_smarty_tpl->tpl_vars['g'] = $__foreach_g_0_saved_item;
}
?>
    </div>
</div>

<?php $_smarty_tpl->smarty->ext->_subtemplate->render($_smarty_tpl, "file:footer.tpl", $_smarty_tpl->cache_id, $_smarty_tpl->compile_id, 0, $_smarty_tpl->cache_lifetime, array(), 0, false);
?>

<?php }
}
